import os
import json
import re
import urllib.parse
from concurrent.futures import ThreadPoolExecutor, as_completed

import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry
from youtube_transcript_api import YouTubeTranscriptApi
from dotenv import load_dotenv

# ==========================================
# LOAD ENVIRONMENT VARIABLES FROM .env FILE
# ==========================================
load_dotenv()
YOUTUBE_API_KEY = os.getenv("YOUTUBE_API_KEY")


def require_api_key():
    """Raises a clear error if the YouTube Data API key is missing.
       Only called for channel operations — single videos don't need it."""
    if not YOUTUBE_API_KEY:
        raise SystemExit(
            "❌ Error: YOUTUBE_API_KEY is required for channel operations.\n"
            "   Create a .env file with: YOUTUBE_API_KEY=your_api_key\n"
            "   (Single-video downloads do not need this key.)"
        )


# ==========================================
# SHARED HTTP SESSION (connection pooling + retries)
# ==========================================
_session = requests.Session()
_retry = Retry(total=3, backoff_factor=0.3, status_forcelist=[429, 500, 502, 503, 504])
_adapter = HTTPAdapter(pool_connections=20, pool_maxsize=50, max_retries=_retry)
_session.mount("https://", _adapter)
_session.mount("http://", _adapter)
_session.headers.update({"User-Agent": "Mozilla/5.0"})


# ==========================================
# SETTINGS
# ==========================================
SETTINGS_FILE = os.path.join("saved", "settings.json")

DEFAULT_SETTINGS = {
    "default_transcript_count": 10,
    "source_preference": "saved",       # "saved" | "api" | "ask"
    "update_check_count": 10,
    "max_workers": 8,
}


def load_settings() -> dict:
    if not os.path.exists(SETTINGS_FILE):
        return dict(DEFAULT_SETTINGS)
    try:
        with open(SETTINGS_FILE, "r", encoding="utf-8") as f:
            data = json.load(f)
        merged = dict(DEFAULT_SETTINGS)
        merged.update({k: v for k, v in data.items() if k in DEFAULT_SETTINGS})
        return merged
    except (json.JSONDecodeError, OSError):
        return dict(DEFAULT_SETTINGS)


def save_settings(settings: dict):
    os.makedirs(os.path.dirname(SETTINGS_FILE), exist_ok=True)
    with open(SETTINGS_FILE, "w", encoding="utf-8") as f:
        json.dump(settings, f, indent=4)


def _prompt_int(prompt: str, current: int, lo: int = 1, hi: int = 1000) -> int:
    while True:
        raw = input(prompt).strip()
        if raw == "":
            return current
        try:
            n = int(raw)
            if lo <= n <= hi:
                return n
        except ValueError:
            pass
        print(f"  ⚠️  Enter a whole number between {lo} and {hi}.")


def settings_menu(settings: dict) -> dict:
    while True:
        print("\n=== Settings ===")
        print(f"1. Default transcript download = {settings['default_transcript_count']}")
        print(f"2. Use API or saved             = {settings['source_preference']}")
        print(f"3. Videos to check before updating playlist = {settings['update_check_count']}")
        print(f"4. Max parallel downloads       = {settings['max_workers']}")
        print("5. Reset to defaults")
        print("6. Back")
        choice = input("Enter number to change, 'r' to reset, or 'q' to go back: ").strip().lower()

        if choice in ("q", "6", ""):
            save_settings(settings)
            print("💾 Settings saved.")
            return settings

        if choice in ("r", "5"):
            settings = dict(DEFAULT_SETTINGS)
            save_settings(settings)
            print("✅ Settings reset to defaults.")
            continue

        if choice == "1":
            settings["default_transcript_count"] = _prompt_int(
                f"  Default transcript count [current {settings['default_transcript_count']}, 1-1000]: ",
                settings["default_transcript_count"])
            save_settings(settings)
            print(f"  ✅ Set to {settings['default_transcript_count']}.")

        elif choice == "2":
            raw = input(f"  Use saved / api / ask [current {settings['source_preference']}]: ").strip().lower()
            if raw in ("saved", "api", "ask"):
                settings["source_preference"] = raw
                save_settings(settings)
                print(f"  ✅ Set to {raw}.")
            elif raw:
                print("  ⚠️  Choose: saved / api / ask")

        elif choice == "3":
            settings["update_check_count"] = _prompt_int(
                f"  Update-check count [current {settings['update_check_count']}, 1-1000]: ",
                settings["update_check_count"])
            save_settings(settings)
            print(f"  ✅ Set to {settings['update_check_count']}.")

        elif choice == "4":
            settings["max_workers"] = _prompt_int(
                f"  Max parallel downloads [current {settings['max_workers']}, 1-32]: ",
                settings["max_workers"], lo=1, hi=32)
            save_settings(settings)
            print(f"  ✅ Set to {settings['max_workers']}.")

        else:
            print("  ⚠️  Unknown choice.")


# ==========================================
# HELPERS
# ==========================================
_sanitize_re = re.compile(r'[\\/*?:"<>|]')


def sanitize(name: str) -> str:
    return _sanitize_re.sub("", name).strip()


_video_id_patterns = [
    re.compile(r"(?:v=|\/shorts\/|\/embed\/|\/v\/|youtu\.be\/|\/watch\?v=)([a-zA-Z0-9_-]{11})"),
    re.compile(r"^([a-zA-Z0-9_-]{11})$"),
]


def extract_video_id(url_or_id: str) -> str:
    for pattern in _video_id_patterns:
        match = pattern.search(url_or_id)
        if match:
            return match.group(1)
    return url_or_id.strip()


def ask_transcript_count(default: int) -> int:
    while True:
        raw = input(f"How many transcripts to download? [default {default}, 1-1000]: ").strip()
        if raw == "":
            return default
        try:
            count = int(raw)
        except ValueError:
            print("  ⚠️  Please enter a whole number between 1 and 1000.")
            continue
        if count < 1 or count > 1000:
            print("  ⚠️  Number must be between 1 and 1000.")
            continue
        return count


def get_transcript_path(channel_handle: str, video_title: str) -> str:
    safe_channel = sanitize(channel_handle)
    safe_title = sanitize(video_title)
    return os.path.join("saved", "transcript", safe_channel, f"{safe_title}.txt")


# ==========================================
# YOUTUBE API  (using shared session)
# ==========================================
def get_channel_uploads_playlist(identifier: str):
    require_api_key()
    clean_id = identifier.strip()

    if clean_id.startswith("UC") and len(clean_id) == 24:
        url = f"https://www.googleapis.com/youtube/v3/channels?part=contentDetails,snippet&id={clean_id}&key={YOUTUBE_API_KEY}"
    else:
        handle = clean_id if clean_id.startswith("@") else f"@{clean_id}"
        encoded_handle = urllib.parse.quote(handle)
        url = f"https://www.googleapis.com/youtube/v3/channels?part=contentDetails,snippet&forHandle={encoded_handle}&key={YOUTUBE_API_KEY}"

    try:
        resp = _session.get(url, timeout=20)
        resp.raise_for_status()
        data = resp.json()
        items = data.get("items", [])
        if not items:
            return None, None, None, "Channel not found."

        snippet = items[0]["snippet"]
        channel_title = snippet["title"]
        channel_handle = snippet.get("customUrl", handle)
        uploads_playlist_id = items[0]["contentDetails"]["relatedPlaylists"]["uploads"]
        return channel_title, channel_handle, uploads_playlist_id, None
    except Exception as e:
        return None, None, None, str(e)


_short_re = re.compile(r'#shorts?\b', re.IGNORECASE)


def get_all_playlist_videos(playlist_id: str):
    require_api_key()
    videos = []
    page_token = None

    print("Fetching all uploaded videos (paginating through results)...")
    while True:
        url = f"https://www.googleapis.com/youtube/v3/playlistItems?part=snippet&playlistId={playlist_id}&maxResults=50&key={YOUTUBE_API_KEY}"
        if page_token:
            url += f"&pageToken={page_token}"

        try:
            resp = _session.get(url, timeout=20)
            resp.raise_for_status()
            data = resp.json()
            for item in data.get("items", []):
                snippet = item["snippet"]
                title = snippet["title"]
                description = snippet.get("description", "")
                is_short = bool(_short_re.search(title) or _short_re.search(description))
                videos.append({
                    "video_name": title,
                    "id": snippet["resourceId"]["videoId"],
                    "description": description,
                    "publishedAt": snippet.get("publishedAt", ""),
                    "type": "short" if is_short else "video",
                })
            page_token = data.get("nextPageToken")
            if not page_token:
                break
        except Exception as e:
            print(f"Error fetching playlist items: {e}")
            break

    return videos


def load_saved_playlist(channel_handle: str):
    dir_path = os.path.join("saved", "upload_playlist")
    safe_handle = sanitize(channel_handle)
    vid_file = os.path.join(dir_path, f"{safe_handle}_videos.json")
    shorts_file = os.path.join(dir_path, f"{safe_handle}_shorts.json")

    if not (os.path.exists(vid_file) and os.path.exists(shorts_file)):
        return None

    try:
        with open(vid_file, "r", encoding="utf-8") as f:
            vdata = json.load(f)
        with open(shorts_file, "r", encoding="utf-8") as f:
            sdata = json.load(f)
    except (json.JSONDecodeError, OSError) as e:
        print(f"⚠️  Could not read saved playlist ({e}); falling back to API.")
        return None

    videos = vdata.get("videos", []) + sdata.get("videos", [])
    videos.sort(key=lambda v: v.get("publishedAt", ""), reverse=True)
    return videos


def _print_video_list(label: str, items: list, limit: int = 100):
    print(f"\n{label} ({len(items)}):")
    if not items:
        print("   (None)")
        return
    for i, v in enumerate(items[:limit], 1):
        print(f"   {i}. {v['video_name']} (ID: {v['id']})")
    if len(items) > limit:
        print(f"   ... and {len(items) - limit} more (truncated for display)")


def print_playlist_summary(videos: list):
    regular = [v for v in videos if v["type"] == "video"]
    shorts = [v for v in videos if v["type"] == "short"]
    print("\n" + "=" * 65)
    print("📋 CHANNEL UPLOAD PLAYLIST SUMMARY")
    print("=" * 65)
    _print_video_list("🎬 REGULAR VIDEOS", regular)
    _print_video_list("📱 SHORTS", shorts)
    print("=" * 65 + "\n")


def save_separated_playlists_json(channel_handle: str, videos: list):
    dir_path = os.path.join("saved", "upload_playlist")
    os.makedirs(dir_path, exist_ok=True)

    safe_handle = sanitize(channel_handle)
    regular = [v for v in videos if v["type"] == "video"]
    shorts = [v for v in videos if v["type"] == "short"]

    vid_file = os.path.join(dir_path, f"{safe_handle}_videos.json")
    with open(vid_file, "w", encoding="utf-8") as f:
        json.dump({"channel": channel_handle, "total": len(regular), "videos": regular}, f, indent=4, ensure_ascii=False)
    print(f"📁 Saved Videos Playlist JSON: {vid_file}")

    shorts_file = os.path.join(dir_path, f"{safe_handle}_shorts.json")
    with open(shorts_file, "w", encoding="utf-8") as f:
        json.dump({"channel": channel_handle, "total": len(shorts), "videos": shorts}, f, indent=4, ensure_ascii=False)
    print(f"📁 Saved Shorts Playlist JSON: {shorts_file}")


# ==========================================
# TRANSCRIPTS
# ==========================================
def format_transcript_text(snippets) -> str:
    lines, chunk = [], []
    for s in snippets:
        text = s.text.strip()
        if not text:
            continue
        chunk.append(text)
        if text.endswith(('.', '!', '?')) or len(chunk) >= 6:
            lines.append(" ".join(chunk))
            chunk = []
    if chunk:
        lines.append(" ".join(chunk))
    return "\n\n".join(lines)


def save_transcript_file(channel_handle: str, video_title: str, video_id: str, transcript_snippets) -> str:
    file_path = get_transcript_path(channel_handle, video_title)
    os.makedirs(os.path.dirname(file_path), exist_ok=True)

    formatted = format_transcript_text(transcript_snippets) if transcript_snippets else "[Transcript unavailable]"

    with open(file_path, "w", encoding="utf-8") as f:
        f.write(f"Channel: {channel_handle}\n")
        f.write(f"Video Title: {video_title}\n")
        f.write(f"Video ID: {video_id}\n")
        f.write(f"URL: https://youtu.be/{video_id}\n")
        f.write("=" * 60 + "\n\n")
        f.write(formatted)
    return file_path


def get_transcript_snippets(video_id: str):
    try:
        return YouTubeTranscriptApi().fetch(video_id)
    except Exception:
        return None


def _download_one(channel_handle: str, vid: dict):
    """Worker: fetch transcript + save file. Returns (path, had_transcript)."""
    snippets = get_transcript_snippets(vid["id"])
    path = save_transcript_file(channel_handle, vid["video_name"], vid["id"], snippets)
    return path, snippets is not None


def download_transcripts_parallel(channel_handle: str, pending: list, max_workers: int):
    """Downloads transcripts concurrently. Returns (success_count, failed_count)."""
    if not pending:
        return 0, 0

    workers = max(1, min(max_workers, len(pending)))
    print(f"\nDownloading {len(pending)} transcript(s) with {workers} parallel worker(s)...\n")

    os.makedirs(os.path.join("saved", "transcript", sanitize(channel_handle)), exist_ok=True)

    success = 0
    total = len(pending)
    with ThreadPoolExecutor(max_workers=workers) as pool:
        futures = {pool.submit(_download_one, channel_handle, v): v for v in pending}
        for done, fut in enumerate(as_completed(futures), 1):
            v = futures[fut]
            try:
                path, had = fut.result()
                icon = "✅" if had else "⚠️ "
                print(f"[{done}/{total}] {icon} {v['video_name']}")
                print(f"           📄 {path}")
                if had:
                    success += 1
            except Exception as e:
                print(f"[{done}/{total}] ❌ {v['video_name']}: {e}")

    return success, total - success


def collect_pending(channel_handle: str, videos: list, needed: int) -> list:
    pending = []
    for v in videos:
        if len(pending) >= needed:
            break
        if not os.path.exists(get_transcript_path(channel_handle, v["video_name"])):
            pending.append(v)
    return pending


# ==========================================
# CHANNEL FLOW
# ==========================================
def handle_channel(user_input: str, settings: dict):
    require_api_key()
    transcript_count = ask_transcript_count(settings["default_transcript_count"])

    print(f"\nResolving channel for {user_input}...")
    channel_title, channel_handle, playlist_id, err = get_channel_uploads_playlist(user_input)
    if err:
        print(f"Error: {err}")
        return

    print(f"Channel Found: {channel_title} ({channel_handle})")

    source_pref = settings["source_preference"]
    if source_pref == "ask":
        resp = input("Use (s)aved playlist or fetch from (a)pi? [s/a, default s]: ").strip().lower() or "s"
        source_pref = "saved" if resp.startswith("s") else "api"

    videos = None
    already_refetched = False

    if source_pref == "api":
        print("📡 Source preference = api — fetching fresh playlist...")
        videos = get_all_playlist_videos(playlist_id)
        save_separated_playlists_json(channel_handle, videos)
        print_playlist_summary(videos)
        already_refetched = True
    else:
        saved = load_saved_playlist(channel_handle)
        if not saved:
            print("📂 No saved playlist found — fetching from API...")
            videos = get_all_playlist_videos(playlist_id)
            save_separated_playlists_json(channel_handle, videos)
            print_playlist_summary(videos)
            already_refetched = True
        else:
            check_n = min(settings["update_check_count"], len(saved))
            top_n = saved[:check_n]
            top_done = sum(1 for v in top_n
                           if os.path.exists(get_transcript_path(channel_handle, v["video_name"])))
            extend_threshold = max(1, check_n // 2)

            if top_done >= check_n:
                print(f"🔄 All top {check_n} videos already saved — refetching playlist from API (cache may be stale)...")
                videos = get_all_playlist_videos(playlist_id)
                save_separated_playlists_json(channel_handle, videos)
                print_playlist_summary(videos)
                already_refetched = True
            elif top_done >= extend_threshold:
                print(f"ℹ️  {top_done}/{check_n} top videos already saved — extending search through full saved list...")
                videos = saved
            else:
                print(f"📂 Using saved playlist ({len(saved)} videos, {top_done}/{check_n} top already saved).")
                videos = saved

    pending = collect_pending(channel_handle, videos, transcript_count)

    if len(pending) < transcript_count and not already_refetched:
        print(f"⚠️  Only {len(pending)}/{transcript_count} pending found in saved list — refetching from API...")
        videos = get_all_playlist_videos(playlist_id)
        save_separated_playlists_json(channel_handle, videos)
        pending = collect_pending(channel_handle, videos, transcript_count)

    if not pending:
        print("\n✨ Nothing to do — all selected transcripts are already saved!")
        return

    success, failed = download_transcripts_parallel(channel_handle, pending, settings["max_workers"])
    print(f"\n✨ Done! {success} saved, {failed} failed (requested: {transcript_count}).")


def handle_single_video(user_input: str):
    video_id = extract_video_id(user_input)
    if not video_id or len(video_id) != 11:
        print("Error: Invalid YouTube link or Video ID.")
        return

    oembed_url = f"https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v={video_id}&format=json"
    try:
        resp = _session.get(oembed_url, timeout=15)
        resp.raise_for_status()
        data = resp.json()
        title = data.get("title", "Unknown Title")
        channel = data.get("author_name", "Unknown Channel")
    except Exception:
        title = "Unknown Title"
        channel = "Unknown Channel"

    if os.path.exists(get_transcript_path(channel, title)):
        print(f"⏭️  Transcript already saved — skipping: {title}")
        return

    snippets = get_transcript_snippets(video_id)
    path = save_transcript_file(channel, title, video_id, snippets)
    print(f"📄 Saved: {path}")
    print("\n✨ Transcript successfully saved!")


# ==========================================
# MAIN
# ==========================================
def main():
    settings = load_settings()

    print("=== YouTube Auto-Saver Tool ===")
    user_input = input(
        "Enter a YouTube video link OR a channel handle OR type 'setting' to edit/view settings: "
    ).strip()

    if not user_input:
        print("Input cannot be empty.")
        return

    if user_input.lower() in ("setting", "settings"):
        settings_menu(settings)
        return

    # Channel if: @handle, UC... id, or short bare word (not an 11-char video ID)
    is_channel = (
        user_input.startswith("@")
        or user_input.startswith("UC")
        or ("/" not in user_input and 12 <= len(user_input) < 30)
    )

    if is_channel:
        handle_channel(user_input, settings)
    else:
        handle_single_video(user_input)


if __name__ == "__main__":
    main()