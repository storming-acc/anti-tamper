import argparse
import json
import random
import re
import sys
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from decoder import decode_script

ORGANIZED_DIR = Path(__file__).resolve().parent / "organized"

SOURCES = [
    "1_slurs.txt",
    "2_profanity_sexual_review.txt",
    "3_single_char.txt",
    "4_very_short_2_to_3_chars.txt",
    "5_numeric_13_digits.txt",
    "6_numeric_other.txt",
    "7_very_long_junk.txt",
    "8_similar_names_grouped.txt",
    "8b_shared_number_prefix.txt",
    "9_unique_text_names.txt",
]

WEBHOOK_RE = re.compile(
    r"https?://(?:canary\.|ptb\.)?discord(?:app)?\.com/api/webhooks/"
    r"(\d{15,25})/([A-Za-z0-9_\-]{50,150})"
)

WEBHOOK_TYPES = {1: "Incoming", 2: "Channel Follower", 3: "Application"}


def snowflake_time(snowflake) -> datetime:
    return datetime.fromtimestamp(
        ((int(snowflake) >> 22) + 1420070400000) / 1000, tz=timezone.utc
    )


def load_ids(path: Path) -> list[str]:
    out = []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        t = line.strip()
        if not t or t.startswith("#"):
            continue
        out.append(t)
    return out


def load_sources() -> dict[str, list[str]]:
    loaded = {}
    for name in SOURCES:
        p = ORGANIZED_DIR / name
        if p.is_file():
            loaded[name] = load_ids(p)
    return loaded


def extract_webhooks(text: str) -> list[str]:
    seen: set[str] = set()
    out: list[str] = []
    for m in WEBHOOK_RE.finditer(text):
        url = f"https://discord.com/api/webhooks/{m.group(1)}/{m.group(2)}"
        if url not in seen:
            seen.add(url)
            out.append(url)
    return out


def get_webhook_info(webhook_url: str, timeout: float = 10.0) -> dict | None:
    parts = webhook_url.strip().rstrip("/").split("/")
    if len(parts) < 2:
        return None
    webhook_id, token = parts[-2], parts[-1]

    req = urllib.request.Request(
        f"https://discord.com/api/v10/webhooks/{webhook_id}/{token}",
        headers={"User-Agent": "webhook-inspector/1.0"},
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        body = e.read().decode(errors="replace").strip()
        return {"_error": f"HTTP {e.code}: {body[:200]}"}
    except urllib.error.URLError as e:
        return {"_error": f"network: {e.reason}"}
    except Exception as e:
        return {"_error": f"{type(e).__name__}: {e}"}


def format_webhook_info(data: dict) -> str:
    if "_error" in data:
        return f"    error: {data['_error']}"

    lines = []
    created = snowflake_time(data["id"])
    lines.append(f"    ID:             {data['id']}  (created {created:%Y-%m-%d %H:%M:%S} UTC)")
    lines.append(f"    Type:           {WEBHOOK_TYPES.get(data.get('type'), data.get('type'))}")
    lines.append(f"    Name:           {data.get('name')}")

    avatar = data.get("avatar")
    if avatar:
        lines.append(f"    Avatar:         https://cdn.discordapp.com/avatars/{data['id']}/{avatar}.png")
    else:
        lines.append(f"    Avatar:         None")

    gid = data.get("guild_id")
    if gid:
        lines.append(f"    Guild ID:       {gid}  (created {snowflake_time(gid):%Y-%m-%d} UTC)")
    else:
        lines.append(f"    Guild ID:       None")

    cid = data.get("channel_id")
    if cid:
        lines.append(f"    Channel ID:     {cid}  (created {snowflake_time(cid):%Y-%m-%d} UTC)")
    else:
        lines.append(f"    Channel ID:     None")

    aid = data.get("application_id")
    if aid:
        lines.append(f"    Application ID: {aid}")

    if user := data.get("user"):
        uid = user["id"]
        lines.append(f"    Created by:     {user.get('username')} ({uid}, made {snowflake_time(uid):%Y-%m-%d} UTC)")

    return "\n".join(lines)


def process_script(
    script_id: str,
    name: str,
    attempt: int,
    max_attempts: int,
    check_alive: bool,
    save_dir: Path | None,
    verbose: bool,
):
    if verbose:
        print(f"[{attempt}/{max_attempts}] {name} :: {script_id}", flush=True)

    try:
        result = decode_script(script_id)
    except Exception:
        return script_id, False, []

    hooks = extract_webhooks(result["script"])
    if not hooks:
        return script_id, False, []

    live_here = False
    hook_results = []
    for url in hooks:
        if check_alive:
            info = get_webhook_info(url)
            if info and "_error" not in info:
                live_here = True
                hook_results.append((url, info))
            else:
                error_msg = info["_error"] if info else "unknown error"
                hook_results.append((url, {"_error": error_msg}))
        else:
            live_here = True
            hook_results.append((url, None))

    if live_here and save_dir is not None:
        save_dir.mkdir(parents=True, exist_ok=True)
        (save_dir / f"{script_id}.lua").write_text(
            result["script"], encoding="utf-8"
        )

    return script_id, live_here, hook_results


def hunt(
    *,
    max_attempts: int,
    check_alive: bool,
    delay: float,
    verbose: bool,
    save_dir: Path | None,
    workers: int,
) -> int:
    sources = load_sources()
    if not sources:
        print(f"no source files found under {ORGANIZED_DIR}", file=sys.stderr)
        return 1

    file_names = list(sources.keys())
    seen_ids: set[str] = set()
    hits = 0

    tasks_to_run = []
    for attempt in range(1, max_attempts + 1):
        name = random.choice(file_names)
        pool = sources[name]
        if not pool:
            continue
        script_id = random.choice(pool)
        if script_id in seen_ids:
            continue
        seen_ids.add(script_id)
        tasks_to_run.append((script_id, name, attempt))

    with ThreadPoolExecutor(max_workers=workers) as executor:
        futures = {
            executor.submit(
                process_script,
                script_id,
                name,
                attempt,
                max_attempts,
                check_alive,
                save_dir,
                verbose,
            ): script_id
            for script_id, name, attempt in tasks_to_run
        }

        for future in as_completed(futures):
            _, live_here, hook_results = future.result()
            if hook_results:
                for url, info in hook_results:
                    print(f"  webhook: {url}", flush=True)
                    if info is not None:
                        if "_error" in info:
                            print(f"    dead: {info['_error']}", flush=True)
                        else:
                            print(format_webhook_info(info), flush=True)

            if live_here:
                hits += 1

            if delay > 0:
                time.sleep(delay)

    print(f"\n{hits} script(s) with live webhook(s) out of {len(seen_ids)} attempted.")
    return 0 if hits else 2


def main(argv: list[str]) -> int:
    p = argparse.ArgumentParser(
        prog="hunt.py",
        description="Random script picker that searches for Discord webhooks.",
    )
    p.add_argument("--max", type=int, default=100, help="max scripts to try (default 100)")
    p.add_argument("--no-check", action="store_true", help="list webhooks without fetching their metadata")
    p.add_argument("--delay", type=float, default=0.0, help="seconds to sleep between fetches")
    p.add_argument("--quiet", action="store_true", help="hide per-attempt progress lines")
    p.add_argument("--save", type=Path, default=None, help="directory to save scripts that contain a live webhook")
    p.add_argument("--workers", type=int, default=10, help="number of concurrent worker threads (default 10)")
    args = p.parse_args(argv[1:])

    return hunt(
        max_attempts=args.max,
        check_alive=not args.no_check,
        delay=args.delay,
        verbose=not args.quiet,
        save_dir=args.save,
        workers=args.workers,
    )


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))