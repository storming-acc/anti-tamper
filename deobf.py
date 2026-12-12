#!/usr/bin/env python3
"""
Deobfuscator for the given Lua script (Moonsec style obfuscation).
Works on Python 3 – tested on Android with Pyroid3.
Usage: python deobf.py obfuscated.lua > clean.lua
"""

import re
import base64
import sys

# ----------------------------------------------------------------------
# 1. Extract the QQ string table from the source
# ----------------------------------------------------------------------
def extract_qq_table(code):
    match = re.search(r'QQ=\{([^}]+)\}', code)
    if not match:
        raise ValueError("Cannot find QQ table")
    content = match.group(1)
    strings = re.findall(r'`([^`]*)`', content)
    return strings

# ----------------------------------------------------------------------
# 2. Extract the swap ranges and reorder the list
# ----------------------------------------------------------------------
def extract_swaps_and_shuffle(strings, code):
    match = re.search(r'for\s+c,d\s+in\s+ipairs\s*\{\{(.+?)\}\}\s*do\s+while', code, re.DOTALL)
    if not match:
        raise ValueError("Cannot find swap loop")
    swaps_text = match.group(1)
    ranges = re.findall(r'\{`(\d+)`-0,`(\d+)`-0\}', swaps_text)
    ranges = [(int(a)-1, int(b)-1) for a,b in ranges]
    for start, end in ranges:
        while start < end:
            strings[start], strings[end] = strings[end], strings[start]
            start += 1
            end -= 1
    return strings

# ----------------------------------------------------------------------
# 3. Extract the custom base64 alphabet from the uL table
# ----------------------------------------------------------------------
def extract_alphabet_from_uL(code):
    # Find the uL table content: uL={ ... },
    match = re.search(r'uL=\{(.+?)\},', code, re.DOTALL)
    if not match:
        raise ValueError("Cannot find uL table")
    content = match.group(1)
    # Parse key-value pairs: key=`number`-0
    # keys can be bare like u, D, +, /   or quoted like ['8'], ["+"]
    pairs = re.findall(r"(?:\[['\"]([^'\"]+)['\"]\]|(\S+?))=`(\d+)`-0", content)
    char_map = {}
    for quoted, bare, num_str in pairs:
        key = quoted if quoted else bare
        char_map[key] = int(num_str)
    # Sort by value and concatenate keys -> the 64‑char alphabet
    alphabet = ''.join(k for k, _ in sorted(char_map.items(), key=lambda item: item[1]))
    if len(alphabet) != 64:
        # If not exactly 64, we may have missed some entries – fallback to a suspect string
        # (This shouldn't happen in a correct Moonsec script)
        long_candidates = re.findall(r'`([^`]{64,})`', code)
        if long_candidates:
            alphabet = long_candidates[0][:64]
        else:
            raise ValueError("Alphabet reconstruction failed")
    return alphabet

# ----------------------------------------------------------------------
# 4. Decode all strings using custom base64
# ----------------------------------------------------------------------
def decode_strings(encoded_list, alphabet):
    standard = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
    trans = str.maketrans(alphabet, standard)
    decoded = []
    for s in encoded_list:
        if not s:
            decoded.append('')
            continue
        s_std = s.translate(trans)
        pad = 4 - len(s_std) % 4
        if pad != 4:
            s_std += '=' * pad
        try:
            decoded.append(base64.b64decode(s_std).decode('utf-8', errors='replace'))
        except Exception:
            decoded.append(s)
    return decoded

# ----------------------------------------------------------------------
# 5. Build index map (original Lua index = number - 18874)
# ----------------------------------------------------------------------
def build_index_map(decoded, base_offset=18874):
    return {i + base_offset: s for i, s in enumerate(decoded)}

# ----------------------------------------------------------------------
# 6. Replace (C+...)(`number`-0) with the decoded string
# ----------------------------------------------------------------------
def replace_string_calls(code, idx_map):
    def repl(m):
        num = int(m.group(1))
        val = idx_map.get(num, m.group(0))
        return repr(val) if isinstance(val, str) else 'nil'
    return re.sub(r'\(C\+`[^`]+`\)\(`(\d+)`-0\)', repl, code)

# ----------------------------------------------------------------------
# 7. Simplify common constant expressions
# ----------------------------------------------------------------------
def simplify_constants(code):
    code = re.sub(r'`(\d+)`-0', r'\1', code)
    code = re.sub(r'`(\d+)`\+0', r'\1', code)
    return code

# ----------------------------------------------------------------------
# Main
# ----------------------------------------------------------------------
def deobfuscate(code):
    qq = extract_qq_table(code)
    qq = extract_swaps_and_shuffle(qq, code)
    alphabet = extract_alphabet_from_uL(code)
    decoded = decode_strings(qq, alphabet)
    idx_map = build_index_map(decoded)
    code = replace_string_calls(code, idx_map)
    code = simplify_constants(code)
    return code

if __name__ == '__main__':
    if len(sys.argv) != 2:
        print("Usage: python deobf.py obfuscated.lua")
        sys.exit(1)
    with open(sys.argv[1], 'r', encoding='utf-8') as f:
        source = f.read()
    result = deobfuscate(source)
    print(result)