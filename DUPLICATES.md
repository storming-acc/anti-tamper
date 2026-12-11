# Duplicate names in your local copy

Computed from the `local-updates` branch itself, so the names match your
local files exactly (no folder prefixes).

`local-updates` holds **667 files with only 567 distinct contents**. **100 files are byte-for-byte copies** of another file in the same folder.

## Section 1 — exact duplicates (safe to delete)

Each of these is byte-identical to the KEEP file next to it. Deleting
every DELETE below cannot lose anything.

```
25ms_antitamper-2(1).lua
25ms_antitamper-2(2).lua
25ms_antitamper-2(3).lua
25ms_antitamper-2-1.lua
25ms_antitamper2.lua
AntiTamper(1).lua
HoneyLUA v1.103 antitamper.txt
HoneyLUA_v1.103_antitamper.lua
KeyForge Anti Tamper.lua (2)(1).txt
KeyForge Anti Tamper.lua (2)(2).txt
LuaWarden_antitamper-main(1).lua
Luraph v14.7 anti tamper(1).txt
Luraph151AntiTamper(1).lua
Mercury_antitamper-v4.4(1).lua
Wyn anti tamper(1).txt
Wyn anti tamper(2).txt
Wyn v4 anti tamper 🔓.txt
Wyn_anti_tamper.txt
anti_tamper(1).lua
anti_tamper_all_layers.luau(1).txt
antilua_antitamper-v14.0(1).lua
antilua_antitamper-v14.0(2).lua
antilua_antitamper-v14.0(3).lua
antitamper.lua (3) (1) (2).txt
antitamper.luau (1).txt
antitamper.luau (2).txt
antitamper_honeylua.luau(1).txt
antitamper_luavex25.luau.txt
antitamper_luavm.luau(1).txt
antitamper_xngot.luau(1).txt
centurion_antitamper-26.2(1).lua
centurion_antitamper-26.2(2).lua
centurion_antitamper-26.2(3).lua
centurion_v6_antitamper(1).lua
centurion_v6_antitamper.lua
ercveil(1).lua
flowvm_antitamper-v14.0(1).lua
flowvm_antitamper-v14.0(2).lua
flowvm_antitamper-v14.0(3).lua
goofyscator_antitamper-v13.3(1).lua
goofyscator_antitamper-v14(1).lua
goofyscator_antitamper-v14(2).lua
goofyscator_antitamper-v14(3).lua
hi(1).lua
lhex_antitamper(1).lua
lhex_antitamper(2).lua
lhex_antitamper(3).lua
luaq anti tamper(1).txt
luaq anti tamper(2).txt
luaq_anti_tamper.txt
luavex_DTC(1).txt
luraph.lua(1).txt
luraph152antitamper(1).lua
lynd(1).lua
mercury4_4(1).lua
mercury_antitamper-v4.3(1).lua
mercury_antitamper-v4.3(2).lua
mercury_antitamper-v4.3.lua(1).txt
mercury_antitamper-v4.3.lua.txt
mercury_antitamper.lua.txt
message (6).txt
message-3(1).txt
message-4(1).txt
message-4(2).txt
message12.txt
nnrsqqj(1).txt
obscura anti tamper.lua(1).txt
obscura anti tamper.lua(2).txt
obscura.lua (1) (1).txt
polsec_antitamper(1).lua
polsec_antitamper(2).lua
polsec_antitamper(3).lua
shit273.lua
shit375.lua
shit387.lua
snowveil V3.8 anti tamper.txt
snowveil38_antitamper(1).lua
snowveil38_antitamper.lua
snowveil_antitamper-v4(1).lua
snowveil_antitamper-v4(2).lua
snowveil_antitamper-v4(3).lua
soteria anti tamper.lua (1) (1)(1).txt
soteria anti tamper.lua (1) (1)(2).txt
soteria anti tamper.lua (1) (1).txt
soteria anti tamper.lua (1).txt
soteria_anti_tamper.lua_1_1.txt
soteria_antitamper-v7(1).lua
txvhp92.lua
v1 (from poiuytr).txt
v2.txt
voidbenchmark(1).lua
voltfuscator_antitamper-8.1(1).lua
voltfuscator_antitamper-8.1(2).lua
voltfuscator_antitamper-8.1(3).lua
wrdantitamper(1).lua
wrdantitamper(2).lua
wrdantitamper(3).lua
wynfuscate_antitamper-v5(1).lua
wynfuscate_antitamper-v5(2).lua
wynfuscate_antitamper-v5(3).lua
```

Or as one shell command, run in the folder that holds these files:

```sh
cd /path/to/your/local-updates

while IFS= read -r f; do
  [ -f "$f" ] && rm -- "$f"
done <<'EOF'
25ms_antitamper-2(1).lua
25ms_antitamper-2(2).lua
25ms_antitamper-2(3).lua
25ms_antitamper-2-1.lua
25ms_antitamper2.lua
AntiTamper(1).lua
HoneyLUA v1.103 antitamper.txt
HoneyLUA_v1.103_antitamper.lua
KeyForge Anti Tamper.lua (2)(1).txt
KeyForge Anti Tamper.lua (2)(2).txt
LuaWarden_antitamper-main(1).lua
Luraph v14.7 anti tamper(1).txt
Luraph151AntiTamper(1).lua
Mercury_antitamper-v4.4(1).lua
Wyn anti tamper(1).txt
Wyn anti tamper(2).txt
Wyn v4 anti tamper 🔓.txt
Wyn_anti_tamper.txt
anti_tamper(1).lua
anti_tamper_all_layers.luau(1).txt
antilua_antitamper-v14.0(1).lua
antilua_antitamper-v14.0(2).lua
antilua_antitamper-v14.0(3).lua
antitamper.lua (3) (1) (2).txt
antitamper.luau (1).txt
antitamper.luau (2).txt
antitamper_honeylua.luau(1).txt
antitamper_luavex25.luau.txt
antitamper_luavm.luau(1).txt
antitamper_xngot.luau(1).txt
centurion_antitamper-26.2(1).lua
centurion_antitamper-26.2(2).lua
centurion_antitamper-26.2(3).lua
centurion_v6_antitamper(1).lua
centurion_v6_antitamper.lua
ercveil(1).lua
flowvm_antitamper-v14.0(1).lua
flowvm_antitamper-v14.0(2).lua
flowvm_antitamper-v14.0(3).lua
goofyscator_antitamper-v13.3(1).lua
goofyscator_antitamper-v14(1).lua
goofyscator_antitamper-v14(2).lua
goofyscator_antitamper-v14(3).lua
hi(1).lua
lhex_antitamper(1).lua
lhex_antitamper(2).lua
lhex_antitamper(3).lua
luaq anti tamper(1).txt
luaq anti tamper(2).txt
luaq_anti_tamper.txt
luavex_DTC(1).txt
luraph.lua(1).txt
luraph152antitamper(1).lua
lynd(1).lua
mercury4_4(1).lua
mercury_antitamper-v4.3(1).lua
mercury_antitamper-v4.3(2).lua
mercury_antitamper-v4.3.lua(1).txt
mercury_antitamper-v4.3.lua.txt
mercury_antitamper.lua.txt
message (6).txt
message-3(1).txt
message-4(1).txt
message-4(2).txt
message12.txt
nnrsqqj(1).txt
obscura anti tamper.lua(1).txt
obscura anti tamper.lua(2).txt
obscura.lua (1) (1).txt
polsec_antitamper(1).lua
polsec_antitamper(2).lua
polsec_antitamper(3).lua
shit273.lua
shit375.lua
shit387.lua
snowveil V3.8 anti tamper.txt
snowveil38_antitamper(1).lua
snowveil38_antitamper.lua
snowveil_antitamper-v4(1).lua
snowveil_antitamper-v4(2).lua
snowveil_antitamper-v4(3).lua
soteria anti tamper.lua (1) (1)(1).txt
soteria anti tamper.lua (1) (1)(2).txt
soteria anti tamper.lua (1) (1).txt
soteria anti tamper.lua (1).txt
soteria_anti_tamper.lua_1_1.txt
soteria_antitamper-v7(1).lua
txvhp92.lua
v1 (from poiuytr).txt
v2.txt
voidbenchmark(1).lua
voltfuscator_antitamper-8.1(1).lua
voltfuscator_antitamper-8.1(2).lua
voltfuscator_antitamper-8.1(3).lua
wrdantitamper(1).lua
wrdantitamper(2).lua
wrdantitamper(3).lua
wynfuscate_antitamper-v5(1).lua
wynfuscate_antitamper-v5(2).lua
wynfuscate_antitamper-v5(3).lua
EOF
```

---

## Section 2 — near duplicates (your call)

These differ in bytes (line endings or a few characters) but are the
same code. Deleting one keeps the other, but the bytes are not
identical, so I have not put them in the safe list above.

### 1. 5 files

- `Luraph v14.7 anti tamper(1).txt`
- `Luraph v14.7 anti tamper.txt`
- `luraph14.7antitamper.txt`
- `shit262.lua`
- `shit373.lua`

### 2. 2 files

- `Mercury 4.4 AT.lua`
- `anti tamper.txt`

### 3. 2 files

- `message (9)(1).txt`
- `shit320.lua`

### 4. 2 files

- `nyx.lua`
- `shit380.lua`

### 5. 2 files

- `random5.lua`
- `shit259.lua`

---

## Group by group (Section 1)

**1. keep `25ms_antitamper-2.lua`** — 5 identical files total

- delete `25ms_antitamper-2(1).lua`
- delete `25ms_antitamper-2(2).lua`
- delete `25ms_antitamper-2(3).lua`
- delete `25ms_antitamper-2-1.lua`

**2. keep `25ms_antitamper.lua`** — 2 identical files total

- delete `25ms_antitamper2.lua`

**3. keep `7xtbpzk.txt`** — 2 identical files total

- delete `shit387.lua`

**4. keep `anti.txt`** — 2 identical files total

- delete `anti_tamper(1).lua`

**5. keep `anti_tamper_all_layers.luau.txt`** — 2 identical files total

- delete `anti_tamper_all_layers.luau(1).txt`

**6. keep `antilua_antitamper-v14.0.lua`** — 4 identical files total

- delete `antilua_antitamper-v14.0(1).lua`
- delete `antilua_antitamper-v14.0(2).lua`
- delete `antilua_antitamper-v14.0(3).lua`

**7. keep `antitamper.lua_3_1_2.txt`** — 2 identical files total

- delete `antitamper.lua (3) (1) (2).txt`

**8. keep `antitamper.luau.txt`** — 2 identical files total

- delete `antitamper.luau (1).txt`

**9. keep `AntiTamper2.lua`** — 2 identical files total

- delete `AntiTamper(1).lua`

**10. keep `antitamper_aztmoon109.luau.txt`** — 2 identical files total

- delete `antitamper.luau (2).txt`

**11. keep `antitamper_honeylua.luau.txt`** — 2 identical files total

- delete `antitamper_honeylua.luau(1).txt`

**12. keep `antitamper_luavex.luau.txt`** — 2 identical files total

- delete `antitamper_luavex25.luau.txt`

**13. keep `antitamper_luavm.luau.txt`** — 2 identical files total

- delete `antitamper_luavm.luau(1).txt`

**14. keep `antitamper_xngot.luau.txt`** — 2 identical files total

- delete `antitamper_xngot.luau(1).txt`

**15. keep `centurion_antitamper-26.2.lua`** — 4 identical files total

- delete `centurion_antitamper-26.2(1).lua`
- delete `centurion_antitamper-26.2(2).lua`
- delete `centurion_antitamper-26.2(3).lua`

**16. keep `ercveil.lua`** — 2 identical files total

- delete `ercveil(1).lua`

**17. keep `flowvm_antitamper-v14.0.lua`** — 4 identical files total

- delete `flowvm_antitamper-v14.0(1).lua`
- delete `flowvm_antitamper-v14.0(2).lua`
- delete `flowvm_antitamper-v14.0(3).lua`

**18. keep `goofyscator_antitamper-v13.3.lua`** — 2 identical files total

- delete `goofyscator_antitamper-v13.3(1).lua`

**19. keep `goofyscator_antitamper-v14.lua`** — 4 identical files total

- delete `goofyscator_antitamper-v14(1).lua`
- delete `goofyscator_antitamper-v14(2).lua`
- delete `goofyscator_antitamper-v14(3).lua`

**20. keep `hi.lua`** — 2 identical files total

- delete `hi(1).lua`

**21. keep `HoneyLUA v1.103 antitamper.lua`** — 3 identical files total

- delete `HoneyLUA v1.103 antitamper.txt`
- delete `HoneyLUA_v1.103_antitamper.lua`

**22. keep `KeyForge Anti Tamper.lua (2).txt`** — 3 identical files total

- delete `KeyForge Anti Tamper.lua (2)(1).txt`
- delete `KeyForge Anti Tamper.lua (2)(2).txt`

**23. keep `lhex_antitamper.lua`** — 4 identical files total

- delete `lhex_antitamper(1).lua`
- delete `lhex_antitamper(2).lua`
- delete `lhex_antitamper(3).lua`

**24. keep `luaq anti tamper.txt`** — 4 identical files total

- delete `luaq anti tamper(1).txt`
- delete `luaq anti tamper(2).txt`
- delete `luaq_anti_tamper.txt`

**25. keep `luavex_DTC.txt`** — 2 identical files total

- delete `luavex_DTC(1).txt`

**26. keep `LuaWarden_antitamper-main.lua`** — 2 identical files total

- delete `LuaWarden_antitamper-main(1).lua`

**27. keep `Luraph v14.7 anti tamper.txt`** — 2 identical files total

- delete `Luraph v14.7 anti tamper(1).txt`

**28. keep `luraph.lua.txt`** — 2 identical files total

- delete `luraph.lua(1).txt`

**29. keep `Luraph151AntiTamper.lua`** — 2 identical files total

- delete `Luraph151AntiTamper(1).lua`

**30. keep `luraph152antitamper.lua`** — 2 identical files total

- delete `luraph152antitamper(1).lua`

**31. keep `lynd.lua`** — 2 identical files total

- delete `lynd(1).lua`

**32. keep `mercury antitamper.lua.txt`** — 2 identical files total

- delete `mercury_antitamper.lua.txt`

**33. keep `mercury4_4.lua`** — 2 identical files total

- delete `mercury4_4(1).lua`

**34. keep `mercury_antitamper-v4.3.lua`** — 5 identical files total

- delete `mercury_antitamper-v4.3(1).lua`
- delete `mercury_antitamper-v4.3(2).lua`
- delete `mercury_antitamper-v4.3.lua(1).txt`
- delete `mercury_antitamper-v4.3.lua.txt`

**35. keep `Mercury_antitamper-v4.4.lua`** — 2 identical files total

- delete `Mercury_antitamper-v4.4(1).lua`

**36. keep `message-5.txt`** — 2 identical files total

- delete `message12.txt`

**37. keep `message.lua`** — 4 identical files total

- delete `snowveil V3.8 anti tamper.txt`
- delete `snowveil38_antitamper(1).lua`
- delete `snowveil38_antitamper.lua`

**38. keep `message11.txt`** — 3 identical files total

- delete `message-3(1).txt`
- delete `message-4(1).txt`

**39. keep `message8.txt`** — 2 identical files total

- delete `message-4(2).txt`

**40. keep `nnrsqqj.txt`** — 2 identical files total

- delete `nnrsqqj(1).txt`

**41. keep `obscura anti tamper.lua.txt`** — 3 identical files total

- delete `obscura anti tamper.lua(1).txt`
- delete `obscura anti tamper.lua(2).txt`

**42. keep `obscura.lua (1).txt`** — 2 identical files total

- delete `obscura.lua (1) (1).txt`

**43. keep `polsec_antitamper.lua`** — 4 identical files total

- delete `polsec_antitamper(1).lua`
- delete `polsec_antitamper(2).lua`
- delete `polsec_antitamper(3).lua`

**44. keep `shit258.lua`** — 2 identical files total

- delete `shit375.lua`

**45. keep `shit264.lua`** — 2 identical files total

- delete `shit273.lua`

**46. keep `shit371.lua`** — 2 identical files total

- delete `txvhp92.lua`

**47. keep `shit372.lua`** — 2 identical files total

- delete `message (6).txt`

**48. keep `shit385.lua`** — 3 identical files total

- delete `centurion_v6_antitamper(1).lua`
- delete `centurion_v6_antitamper.lua`

**49. keep `snowveil_antitamper-v4.lua`** — 4 identical files total

- delete `snowveil_antitamper-v4(1).lua`
- delete `snowveil_antitamper-v4(2).lua`
- delete `snowveil_antitamper-v4(3).lua`

**50. keep `soteria_anti_tamper.lua_1.txt`** — 6 identical files total

- delete `soteria anti tamper.lua (1) (1)(1).txt`
- delete `soteria anti tamper.lua (1) (1)(2).txt`
- delete `soteria anti tamper.lua (1) (1).txt`
- delete `soteria anti tamper.lua (1).txt`
- delete `soteria_anti_tamper.lua_1_1.txt`

**51. keep `soteria_antitamper-v7.lua`** — 2 identical files total

- delete `soteria_antitamper-v7(1).lua`

**52. keep `v1 (from poiuytr).lua`** — 2 identical files total

- delete `v1 (from poiuytr).txt`

**53. keep `v2.lua`** — 2 identical files total

- delete `v2.txt`

**54. keep `voidbenchmark.lua`** — 2 identical files total

- delete `voidbenchmark(1).lua`

**55. keep `voltfuscator_antitamper-8.1.lua`** — 4 identical files total

- delete `voltfuscator_antitamper-8.1(1).lua`
- delete `voltfuscator_antitamper-8.1(2).lua`
- delete `voltfuscator_antitamper-8.1(3).lua`

**56. keep `wrdantitamper.lua`** — 4 identical files total

- delete `wrdantitamper(1).lua`
- delete `wrdantitamper(2).lua`
- delete `wrdantitamper(3).lua`

**57. keep `Wyn anti tamper.txt`** — 4 identical files total

- delete `Wyn anti tamper(1).txt`
- delete `Wyn anti tamper(2).txt`
- delete `Wyn_anti_tamper.txt`

**58. keep `Wyn v4 anti tamper.txt`** — 2 identical files total

- delete `Wyn v4 anti tamper 🔓.txt`

**59. keep `wynfuscate_antitamper-v5.lua`** — 4 identical files total

- delete `wynfuscate_antitamper-v5(1).lua`
- delete `wynfuscate_antitamper-v5(2).lua`
- delete `wynfuscate_antitamper-v5(3).lua`

---

667 files - 100 exact duplicates = 567. The 5 near-duplicate groups in
Section 2 account for the remaining difference.
