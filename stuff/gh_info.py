# SYNC_SIG_984A29BF7E-CLD8A
"""Fetch a GitHub user's public profile, commit-author emails, and
optionally scan their repos' text files for email addresses.

Extended with: orgs, social accounts, gists, SSH signing keys, starred
count, richer repo/commit/email metadata, and per-file line numbers.
"""

from __future__ import annotations

import argparse
import contextlib
import csv
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import Counter
from concurrent.futures import ThreadPoolExecutor, as_completed

API_ROOT = "https://api.github.com"
RAW_ROOT = "https://raw.githubusercontent.com"
USER_AGENT = "github-user-info-and-emails/5.0"
PER_PAGE = 100
MAX_PAGES = 3
TIMEOUT = 15
RETRIES = 3
SCAN_WORKERS = 8
MAX_FILE_BYTES = 200_000


class _SafeRedirect(urllib.request.HTTPRedirectHandler):
    """Drop the Authorization header when a redirect leaves the original host."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        new = super().redirect_request(req, fp, code, msg, headers, newurl)
        if new and urllib.parse.urlsplit(newurl).netloc != urllib.parse.urlsplit(req.full_url).netloc:
            new.remove_header("Authorization")
        return new


_OPENER = urllib.request.build_opener(_SafeRedirect)


def _build_request(url, token, accept="application/vnd.github+json"):
    headers = {
        "Accept": accept,
        "X-GitHub-Api-Version": "2022-11-28",
        "User-Agent": USER_AGENT,
    }
    if token:
        headers["Authorization"] = f"Bearer {token}"
    return urllib.request.Request(url, headers=headers)


def _wait_seconds(headers):
    if not headers:
        return None
    ra = headers.get("Retry-After")
    if ra and str(ra).isdigit():
        return float(ra)
    reset = headers.get("X-RateLimit-Reset")
    if reset and str(reset).isdigit():
        return max(0.0, int(reset) - time.time())
    return None


def _get_json(url, token=None, rl=None):
    delay = 1.0
    for attempt in range(RETRIES):
        try:
            with _OPENER.open(_build_request(url, token), timeout=TIMEOUT) as resp:
                if rl is not None:
                    rl["remaining"] = resp.headers.get("X-RateLimit-Remaining")
                    rl["reset"] = resp.headers.get("X-RateLimit-Reset")
                return json.load(resp), resp.headers
        except urllib.error.HTTPError as exc:
            hdrs = exc.headers or {}
            if rl is not None:
                rl["remaining"] = hdrs.get("X-RateLimit-Remaining", rl.get("remaining"))
                rl["reset"] = hdrs.get("X-RateLimit-Reset", rl.get("reset"))
            if exc.code == 404:
                raise RuntimeError("not found") from exc
            if exc.code in (403, 429):
                limited = (
                    exc.code == 429
                    or hdrs.get("Retry-After")
                    or hdrs.get("X-RateLimit-Remaining") == "0"
                )
                if limited:
                    wait = _wait_seconds(hdrs) or 60.0
                    raise RuntimeError(
                        f"rate limited; retry in ~{int(wait)}s (set GITHUB_TOKEN)"
                    ) from exc
                raise RuntimeError("forbidden (token scope or blocked resource)") from exc
            if exc.code >= 500 and attempt < RETRIES - 1:
                time.sleep(delay)
                delay *= 2
                continue
            raise RuntimeError(f"HTTP {exc.code} {exc.reason}") from exc
        except (urllib.error.URLError, TimeoutError) as exc:
            if attempt < RETRIES - 1:
                time.sleep(delay)
                delay *= 2
                continue
            raise RuntimeError(f"network error: {getattr(exc, 'reason', exc)}") from exc
    raise RuntimeError(f"giving up on {url}")


def _next_link(headers):
    link = headers.get("Link") if headers else None
    if not link:
        return None
    for part in link.split(","):
        segments = part.split(";")
        if len(segments) > 1 and 'rel="next"' in segments[1]:
            return segments[0].strip().strip("<>")
    return None


def _try(label, fn, *args, **kwargs):
    try:
        return fn(*args, **kwargs)
    except RuntimeError as exc:
        print(f"warning: {label}: {exc}", file=sys.stderr)
        return None


def _fetch_raw(owner, repo, branch, path):
    """Fetch a raw file (no GitHub API quota used). Returns bytes or None."""
    url = f"{RAW_ROOT}/{owner}/{repo}/{urllib.parse.quote(branch)}/{urllib.parse.quote(path)}"
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    for _ in range(2):
        try:
            with _OPENER.open(req, timeout=TIMEOUT) as resp:
                return resp.read(MAX_FILE_BYTES)
        except urllib.error.HTTPError as exc:
            if exc.code < 500:
                return None
        except OSError:
            pass
        time.sleep(0.5)
    return None


PLACEHOLDER_DOMAINS = {
    "example.com", "example.org", "example.net",
    "localhost", "localhost.localdomain",
}
PLACEHOLDER_LOCALS = {
    "you", "your", "yourname", "your.email", "user", "username",
    "name", "email", "test", "foo", "bar", "baz",
}
FILE_TLDS = {
    "png", "jpg", "jpeg", "gif", "webp", "svg", "ico", "css", "js",
    "json", "map", "woff", "woff2", "ttf", "eot", "mp4", "webm",
}


def _is_noise(email):
    local, _, domain = email.partition("@")
    domain = domain.lower()
    local = local.lower()
    if domain == "github.com" or domain.endswith("noreply.github.com"):
        return True
    if domain in PLACEHOLDER_DOMAINS:
        return True
    if local in PLACEHOLDER_LOCALS:
        return True
    if domain.rsplit(".", 1)[-1] in FILE_TLDS:
        return True
    if len(local) < 2 or len(domain.split(".")) < 2:
        return True
    return False


# --------------------------------------------------------------------------- #
# Fetchers
# --------------------------------------------------------------------------- #

def fetch_profile(username, token=None, rl=None):
    url = f"{API_ROOT}/users/{urllib.parse.quote(username, safe='')}"
    data, _ = _get_json(url, token, rl)
    return data


def fetch_emails(username, token=None, max_pages=MAX_PAGES, rl=None):
    """Return {email: {repos: set, names: set, dates: set, commits: int}}
    from recent public push events."""
    url = (
        f"{API_ROOT}/users/{urllib.parse.quote(username, safe='')}"
        f"/events/public?per_page={PER_PAGE}"
    )
    info: dict[str, dict] = {}
    for _ in range(max_pages):
        events, headers = _get_json(url, token, rl)
        if not events:
            break
        for event in events:
            if event.get("type") != "PushEvent":
                continue
            repo = (event.get("repo") or {}).get("name") or ""
            payload = event.get("payload") or {}
            for commit in payload.get("commits") or []:
                author = commit.get("author") or {}
                email = (author.get("email") or "").strip().lower()
                if "@" not in email or _is_noise(email):
                    continue
                entry = info.setdefault(email, {
                    "repos": set(), "names": set(), "dates": set(), "commits": 0,
                })
                entry["repos"].add(repo)
                name = (author.get("name") or "").strip()
                if name:
                    entry["names"].add(name)
                date = (author.get("date") or "").strip()
                if date:
                    entry["dates"].add(date[:10])
                entry["commits"] += 1
        url = _next_link(headers)
        if not url:
            break
    return info


def fetch_gpg_emails(username, token=None, rl=None):
    url = f"{API_ROOT}/users/{urllib.parse.quote(username, safe='')}/gpg_keys"
    keys, _ = _get_json(url, token, rl)
    out = set()
    for key in keys or []:
        for ident in key.get("emails") or []:
            email = (ident.get("email") or "").strip().lower()
            if "@" in email and not _is_noise(email):
                out.add(email)
    return out


def fetch_repos(username, token=None, limit=10, rl=None, include_forks=False):
    if limit <= 0:
        return []
    url = (
        f"{API_ROOT}/users/{urllib.parse.quote(username, safe='')}"
        f"/repos?per_page={PER_PAGE}&sort=updated&type=owner"
    )
    repos = []
    while url and len(repos) < limit:
        data, headers = _get_json(url, token, rl)
        if not data:
            break
        repos.extend(r for r in data if include_forks or not r.get("fork"))
        url = _next_link(headers)
    return repos[:limit]


def fetch_orgs(username, token=None, rl=None):
    url = f"{API_ROOT}/users/{urllib.parse.quote(username, safe='')}/orgs?per_page=100"
    data, _ = _get_json(url, token, rl)
    return [(o.get("login"), o.get("description")) for o in data or []]


def fetch_social_accounts(username, token=None, rl=None):
    url = f"{API_ROOT}/users/{urllib.parse.quote(username, safe='')}/social_accounts"
    data, _ = _get_json(url, token, rl)
    return [(s.get("provider"), s.get("url")) for s in data or []]


def fetch_gists(username, token=None, limit=5, rl=None):
    url = (
        f"{API_ROOT}/users/{urllib.parse.quote(username, safe='')}"
        f"/gists?per_page={min(max(limit, 1), 100)}"
    )
    data, _ = _get_json(url, token, rl)
    out = []
    for g in (data or [])[:limit]:
        out.append({
            "id": g.get("id"),
            "description": g.get("description"),
            "files": list((g.get("files") or {}).keys()),
            "public": g.get("public"),
            "created_at": g.get("created_at"),
            "updated_at": g.get("updated_at"),
            "comments": g.get("comments"),
            "html_url": g.get("html_url"),
        })
    return out


def fetch_ssh_signing_keys(username, token=None, rl=None):
    url = f"{API_ROOT}/users/{urllib.parse.quote(username, safe='')}/ssh_signing_keys"
    data, _ = _get_json(url, token, rl)
    return [
        {"title": k.get("title"), "created_at": k.get("created_at"),
         "key_preview": (k.get("key") or "")[:40]}
        for k in data or []
    ]


def fetch_starred_count(username, token=None, rl=None):
    """Number of repos the user has starred (uses Link header trick)."""
    url = f"{API_ROOT}/users/{urllib.parse.quote(username, safe='')}/starred?per_page=1"
    try:
        with _OPENER.open(_build_request(url, token), timeout=TIMEOUT) as resp:
            body = resp.read()
            headers = resp.headers
    except urllib.error.HTTPError as exc:
        raise RuntimeError(f"HTTP {exc.code}") from exc
    data = json.loads(body)
    for part in (headers.get("Link") or "").split(","):
        if 'rel="last"' in part:
            m = re.search(r"[?&]page=(\d+)", part)
            if m:
                return int(m.group(1))
    return len(data) if isinstance(data, list) else 0


# --------------------------------------------------------------------------- #
# File scanning
# --------------------------------------------------------------------------- #

TEXT_EXTS = {
    ".md", ".markdown", ".rst", ".txt", ".adoc",
    ".py", ".js", ".ts", ".jsx", ".tsx", ".mjs", ".cjs",
    ".rb", ".go", ".rs", ".java", ".kt", ".swift",
    ".c", ".h", ".cpp", ".hpp", ".cs", ".php", ".pl",
    ".sh", ".bash", ".zsh", ".fish",
    ".json", ".yaml", ".yml", ".toml", ".ini", ".cfg", ".conf",
    ".xml", ".html", ".htm", ".css", ".scss", ".less", ".svg",
    ".lock", ".sum",
}
TEXT_BASENAMES = {
    "readme", "license", "licence", "authors", "contributors",
    "maintainers", "codeowners", "code_of_conduct", "contributing",
    ".mailmap", ".gitconfig", ".npmrc", ".pypirc", ".netrc", "owners",
}


def _list_text_files(tree):
    paths = []
    for entry in tree.get("tree") or []:
        if entry.get("type") != "blob":
            continue
        path = entry.get("path") or ""
        size = entry.get("size") or 0
        if size > MAX_FILE_BYTES:
            continue
        base = path.rsplit("/", 1)[-1]
        ext = os.path.splitext(base)[1].lower()
        if ext not in TEXT_EXTS and base.lower() not in TEXT_BASENAMES:
            continue
        paths.append(path)
    return paths


EMAIL_RE = re.compile(r"[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}")


def _scan_one_repo(owner, repo, branch, max_files, token, rl):
    """Return {email: set("repo/path:line")} from text files of one repo."""
    tree_url = (
        f"{API_ROOT}/repos/{urllib.parse.quote(owner, safe='')}"
        f"/{urllib.parse.quote(repo, safe='')}"
        f"/git/trees/{urllib.parse.quote(branch, safe='')}?recursive=1"
    )
    tree, _ = _get_json(tree_url, token, rl)
    if tree.get("truncated"):
        print(
            f"warning: {owner}/{repo}: tree truncated by GitHub, "
            f"scanning first {max_files} text files only",
            file=sys.stderr,
        )
    paths = _list_text_files(tree)[:max_files]
    if not paths:
        return {}

    found = {}

    def one(path):
        return path, _fetch_raw(owner, repo, branch, path)

    with ThreadPoolExecutor(max_workers=SCAN_WORKERS) as pool:
        futures = [pool.submit(one, p) for p in paths]
        for fut in as_completed(futures):
            path, data = fut.result()
            if not data:
                continue
            text = data.decode("utf-8", errors="ignore")
            for lineno, line in enumerate(text.splitlines(), 1):
                for match in EMAIL_RE.findall(line):
                    email = match.lower().strip(".")
                    if _is_noise(email):
                        continue
                    found.setdefault(email, set()).add(f"{repo}/{path}:{lineno}")
    return found


def scan_repo_files(username, repos, token=None, max_files_per_repo=100, rl=None):
    """Aggregate emails across a list of repo dicts."""
    aggregate = {}
    for repo in repos:
        owner = (repo.get("owner") or {}).get("login") or username
        name = repo.get("name")
        branch = repo.get("default_branch") or "main"
        if not name:
            continue
        try:
            found = _scan_one_repo(owner, name, branch, max_files_per_repo, token, rl)
        except RuntimeError as exc:
            print(f"warning: scan {owner}/{name}: {exc}", file=sys.stderr)
            continue
        for email, refs in found.items():
            aggregate.setdefault(email, set()).update(refs)
    return aggregate


# --------------------------------------------------------------------------- #
# Printing helpers
# --------------------------------------------------------------------------- #

def _val(data, key, default="n/a"):
    v = data.get(key)
    return default if v is None or v == "" else v


def print_profile(profile):
    created_raw = profile.get("created_at")
    created = created_raw[:10] if created_raw else "n/a"
    updated_raw = profile.get("updated_at")
    updated = updated_raw[:10] if updated_raw else "n/a"
    hireable = profile.get("hireable")
    hireable_str = "yes" if hireable else ("no" if hireable is False else "n/a")
    lines = [
        ("login",     _val(profile, "login")),
        ("name",      _val(profile, "name")),
        ("id",        _val(profile, "id")),
        ("type",      _val(profile, "type")),
        ("hireable",  hireable_str),
        ("bio",       str(_val(profile, "bio"))[:80]),
        ("location",  _val(profile, "location")),
        ("company",   _val(profile, "company")),
        ("email",     _val(profile, "email")),
        ("twitter",   _val(profile, "twitter_username")),
        ("blog",      _val(profile, "blog")),
        ("followers", _val(profile, "followers", 0)),
        ("following", _val(profile, "following", 0)),
        ("repos",     _val(profile, "public_repos", 0)),
        ("gists",     _val(profile, "public_gists", 0)),
        ("created",   created),
        ("updated",   updated),
        ("profile",   _val(profile, "html_url")),
    ]
    print("GitHub user info")
    print("=" * 40)
    for k, v in lines:
        print(f"{k + ':':<11} {v}")
    print()


def _print_email_block(title, mapping):
    if not mapping:
        return
    print(f"{title} ({len(mapping)} found):")
    for email in sorted(mapping):
        info = mapping[email]
        if isinstance(info, dict):
            parts = []
            names = sorted(info.get("names") or [])
            if names:
                shown = names[:2]
                parts.append(", ".join(shown) + (f" +{len(names)-2}" if len(names) > 2 else ""))
            commits = info.get("commits") or 0
            if commits:
                parts.append(f"{commits} commit(s)")
            dates = sorted(info.get("dates") or [])
            if dates:
                parts.append(dates[0] if len(dates) == 1 else f"{dates[0]}..{dates[-1]}")
            repos = sorted(info.get("repos") or [])
            if repos:
                preview = ", ".join(repos[:2])
                if len(repos) > 2:
                    preview += f", +{len(repos) - 2}"
                parts.append(preview)
            detail = "  [" + " | ".join(parts) + "]" if parts else ""
            print(f"  - {email}{detail}")
        else:
            ctx = sorted(info)
            if not ctx:
                print(f"  - {email}")
                continue
            preview = ", ".join(ctx[:3])
            if len(ctx) > 3:
                preview += f", +{len(ctx) - 3} more"
            print(f"  - {email}  ({preview})")
    print()


def _domain_summary(mapping):
    c = Counter()
    for e in mapping:
        _, _, domain = e.partition("@")
        if domain:
            c[domain] += 1
    return c


def print_repos(repos):
    if not repos:
        return
    print(f"Recent repositories ({len(repos)}):")
    for r in repos:
        lang = r.get("language") or "-"
        stars = r.get("stargazers_count", 0)
        forks = r.get("forks_count", 0)
        watchers = r.get("watchers_count", 0)
        issues = r.get("open_issues_count", 0)
        pushed = (r.get("pushed_at") or "")[:10]
        desc = (r.get("description") or "").strip()
        topics = r.get("topics") or []
        line = f"  - {r.get('full_name')}  [{lang}, {stars}★, {forks}⑂, {watchers}👁, {issues}△]"
        if pushed:
            line += f"  pushed {pushed}"
        print(line)
        if desc:
            print(f"      {desc[:100]}")
        if topics:
            print(f"      topics: {', '.join(topics[:8])}")
    print()


def print_orgs(orgs):
    if not orgs:
        return
    print(f"Organizations ({len(orgs)}):")
    for login, desc in orgs:
        line = f"  - {login}"
        if desc:
            line += f"  — {desc[:60]}"
        print(line)
    print()


def print_social(accounts):
    if not accounts:
        return
    print(f"Social accounts ({len(accounts)}):")
    for provider, url in accounts:
        print(f"  - {provider}: {url}")
    print()


def print_gists(gists):
    if not gists:
        return
    print(f"Recent gists ({len(gists)}):")
    for g in gists:
        desc = (g.get("description") or "(no description)")[:60]
        files = len(g.get("files") or [])
        print(f"  - {str(g.get('id','?'))[:8]}  {desc}  [{files} file(s)]")
    print()


def print_ssh_keys(keys):
    if not keys:
        return
    print(f"SSH signing keys ({len(keys)}):")
    for k in keys:
        title = k.get("title") or "untitled"
        created = (k.get("created_at") or "")[:10]
        print(f"  - {title}  (added {created})")
    print()


def print_all_emails(rec):
    sources = {}
    for e in rec.get("emails", {}):
        sources.setdefault(e, set()).add("commit")
    for e in rec.get("gpg_emails", []):
        sources.setdefault(e, set()).add("gpg")
    for e in rec.get("file_emails", {}):
        sources.setdefault(e, set()).add("files")
  