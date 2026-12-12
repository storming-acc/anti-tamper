import os
import io
import re
import time
import base64
import logging
import asyncio
import aiohttp
import discord
from datetime import datetime
from discord.ext import commands
from discord import app_commands

try:
    import numpy as np
    HAS_NUMPY = True
except ImportError:
    HAS_NUMPY = False

# Base API/Raw endpoint to fetch script data directly using the extracted ID
BASE_URL = "https://raw.githubusercontent.com/ScriptObfuscator2/Scripts/main/"

logging.basicConfig(level=logging.INFO, format="%(asctime)s [%(levelname)s] %(message)s")

def extract_script_id(input_str: str) -> str:
    """
    Extracts strictly the Script ID from raw IDs, URLs with ?Id=..., 
    or full Roblox loadstring commands.
    """
    input_str = input_str.strip()

    # 1. Look for ?Id= or ?id= parameter in links/loadstrings
    id_param_match = re.search(r'[I|i]d=([a-zA-Z0-9_-]+)', input_str)
    if id_param_match:
        return id_param_match.group(1)

    # 2. Look for standalone numeric/alphanumeric IDs (5+ characters)
    id_direct_match = re.search(r'\b[a-zA-Z0-9_-]{5,}\b', input_str)
    if id_direct_match:
        return id_direct_match.group(0)

    # Fallback: remove non-alphanumeric characters
    return re.sub(r'[^\w_-]', '', input_str)

def base32_decode_fast(data: str) -> bytes:
    clean = data.strip().replace(" ", "").upper()
    missing_padding = (8 - len(clean) % 8) % 8
    if missing_padding:
        clean += "=" * missing_padding
    return base64.b32decode(clean, casefold=True)

def xor_decrypt_fast(data: bytes, key: str) -> str:
    key_bytes = key.encode("utf-8")
    
    if HAS_NUMPY:
        data_arr = np.frombuffer(data, dtype=np.uint8)
        key_arr = np.frombuffer(key_bytes, dtype=np.uint8)
        repeats = (len(data_arr) // len(key_arr)) + 1
        full_key = np.tile(key_arr, repeats)[:len(data_arr)]
        decrypted_bytes = (data_arr ^ full_key).tobytes()
    else:
        decrypted_bytes = bytearray(data)
        k_len = len(key_bytes)
        for i in range(len(decrypted_bytes)):
            decrypted_bytes[i] ^= key_bytes[i % k_len]

    return decrypted_bytes.decode("utf-8", errors="replace")

def decrypt_script(script_field: str, key_field: str) -> str:
    decoded_bytes = base32_decode_fast(script_field)
    return xor_decrypt_fast(decoded_bytes, key_field)

class ScriptBot(commands.Bot):
    def __init__(self):
        intents = discord.Intents.default()
        intents.message_content = True
        super().__init__(command_prefix="!", intents=intents)
        self.session: aiohttp.ClientSession = None

    async def setup_hook(self):
        self.session = aiohttp.ClientSession(headers={
            "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/122.0.0.0 Safari/537.36",
            "Accept": "application/json, text/plain, */*"
        })
        await self.tree.sync()

    async def close(self):
        if self.session:
            await self.session.close()
        await super().close()

bot = ScriptBot()

@bot.event
async def on_ready():
    logging.info(f"Bot active as {bot.user} (ID: {bot.user.id})")

async def fetch_payload(script_id: str):
    url = f"{BASE_URL}{script_id}"
    try:
        async with bot.session.get(url, timeout=10) as resp:
            if resp.status == 404:
                return None, f"Script ID `{script_id}` not found."
            
            resp.raise_for_status()
            data = await resp.json(content_type=None)
            return data, None
    except Exception as e:
        return None, f"Network error: {e}"

@bot.hybrid_command(name="decrypt", description="Extract ID and decrypt Lua script.")
@app_commands.describe(script_input="Script ID, web URL, or loadstring command")
async def decrypt_command(ctx: commands.Context, *, script_input: str):
    await ctx.defer()
    
    start_time = time.perf_counter()

    # Extract ONLY the script ID regardless of input format
    script_id = extract_script_id(script_input)
    if not script_id:
        await ctx.send("❌ Could not extract a valid Script ID from your input.")
        return

    data, error = await fetch_payload(script_id)
    if error or not data:
        await ctx.send(f"❌ {error or 'Failed to retrieve payload.'}")
        return

    if "Script" not in data or "Key" not in data:
        await ctx.send(f"❌ Payload for `{script_id}` missing required 'Script' or 'Key' fields.")
        return

    try:
        decrypted_script = await asyncio.to_thread(decrypt_script, data["Script"], data["Key"])
    except Exception as e:
        await ctx.send(f"❌ Decryption failed: {e}")
        return

    elapsed = time.perf_counter() - start_time
    now = datetime.now()
    date_str = f"{now.month}/{now.day}/{now.year}"
    
    header = f"{ctx.author.mention} Took **{elapsed:.4f}s** • {date_str}"

    if len(decrypted_script) <= 1800:
        await ctx.send(f"{header}\n```lua\n{decrypted_script}\n```")
    else:
        file_data = io.BytesIO(decrypted_script.encode("utf-8"))
        discord_file = discord.File(fp=file_data, filename=f"{script_id}.lua")
        await ctx.send(content=header, file=discord_file)

if __name__ == "__main__":
    TOKEN = os.getenv("DISCORD_BOT_TOKEN", "YOUR_BOT_TOKEN_HERE")
    bot.run(TOKEN)