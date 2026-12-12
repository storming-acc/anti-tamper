import requests
import random
import time
from pathlib import Path

# ==========================================
# ROBLOX RANDOM ACCOUNT FILTER
# ==========================================
MIN_USER_ID = 100_000_000
MAX_USER_ID = 2_000_000_000   # adjust if needed
MIN_USERNAME_LENGTH = 7
TARGET_ACCOUNTS = 10          # how many valid accounts to find
MAX_ATTEMPTS = 5000           # safety limit
EXCLUDED_USER_IDS = {
    # Add known famous account IDs here
}
OUTPUT_FILE = "passed_accounts.txt"
BACON_HAIR_ID = 63690008      # Pal Hair asset ID

session = requests.Session()
session.headers.update({
    "User-Agent": "RobloxRandomAccountVerifier/1.0"
})

def get_user(user_id):
    url = f"https://users.roblox.com/v1/users/{user_id}"
    try:
        response = session.get(url, timeout=15)
        if response.status_code != 200:
            return None
        return response.json()
    except requests.RequestException:
        return None

def has_bacon_hair(user_id):
    """Check if the user wears the Pal Hair (bacon hair) asset."""
    url = f"https://avatar.roblox.com/v1/users/{user_id}/avatar"
    try:
        response = session.get(url, timeout=15)
        if response.status_code != 200:
            return False
        data = response.json()
        assets = data.get("assets", [])
        for asset in assets:
            if asset.get("id") == BACON_HAIR_ID:
                return True
        return False
    except requests.RequestException:
        return False

def verify_account(user_id):
    user = get_user(user_id)
    if not user:
        return None

    username = user.get("name", "")
    display_name = user.get("displayName", "")

    checks = {
        "Minimum UserId": user_id >= MIN_USER_ID,
        "Username length": len(username) >= MIN_USERNAME_LENGTH,
        "Same username/display name": username == display_name,
        "Not excluded": user_id not in EXCLUDED_USER_IDS,
        "Bacon hair (Pal Hair)": has_bacon_hair(user_id),
    }

    for name, passed in checks.items():
        if not passed:
            print(f"  [FAIL] {name} for {user_id} ({username})")
            return None

    print(f"  [PASS] {user_id} - {username}")
    return {
        "id": user_id,
        "username": username,
        "display_name": display_name,
    }

def main():
    found = []
    attempts = 0

    while len(found) < TARGET_ACCOUNTS and attempts < MAX_ATTEMPTS:
        attempts += 1
        # Random user ID in the allowed range
        user_id = random.randint(MIN_USER_ID, MAX_USER_ID)
        print(f"\nAttempt {attempts}: checking ID {user_id}")

        result = verify_account(user_id)
        if result:
            found.append(result)
            print(f"[SAVED] {result['username']} (ID: {result['id']})")
        else:
            print(f"[SKIPPED] {user_id}")

        time.sleep(1)  # be kind to the API

    with open(OUTPUT_FILE, "w", encoding="utf-8") as f:
        for acc in found:
            f.write(f"{acc['id']} - {acc['username']}\n")

    print("\n================================")
    print(f"Accounts found: {len(found)} / {TARGET_ACCOUNTS}")
    print(f"Total attempts: {attempts}")
    print(f"Saved to: {OUTPUT_FILE}")
    print("================================")

if __name__ == "__main__":
    main()