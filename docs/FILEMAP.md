# File map

Where the original wire names went. Useful if you had a bookmark, a note, or an
older version of `dtc_merged.lua` that cited a file by its original name.

## Probes

The `shitN.lua`, `tNNN.lua` and `randomN.lua` names carried no information — they
were a download counter. Each was classified by reading the code and looking for
the distinctive API it exercises, then filed under `probes/<topic>/<subject>/`.

Numbering inside a bucket is arbitrary but stable.

| Original | Where it lives now |
|---|---|
| `shitN.lua`, `tNNN.lua`, `randomN.lua` | `probes/<topic>/<subject>/NN.lua` |

Topic folders: `clock`, `physics`, `debug`, `hooks`, `buffer`, `bit32`,
`strings`, `async`, `cloning`, `hierarchy`, `attributes`, `signals`,
`datatypes`, `enums`, `envlocking`, `services`, `errors`, `runtime`, `stdlib`,
`tween`, `misc`.

Some buckets grew past 24 files and were chunked (`clone-1`, `clone-2`,
`global-presence-1` … `-5`). Chunking is cosmetic; a `-2` is not a different
kind of check.

Two buckets are honest catch-alls:

- `probes/stdlib/global-presence/` — probes that only assert a library or global
  exists and has the expected type.
- `probes/misc/` — 29 probes with no distinctive API to file them by.

## Named files

| Original | New path |
|---|---|
| `README.md` | `docs/README.md` |
| `CLEANUP.md` | `docs/CLEANUP.md` |
| `dtc_merged.md` | `docs/dtc_merged.md` |
| `dump-inventory-notes.txt` | `docs/dump-inventory-notes.txt` |
| `dtc_merged.lua` | `dtc_merged.lua` (unchanged, repository root) |
| `dtc_test.lua` | `tests/dtc_test.lua` |
| `obfuscator_signature_scan.py` | `tools/obfuscator_signature_scan.py` |
| `--500 DTC Check.txt` | `bulk/500-dtc-check.txt` |
| `639 DTC.txt` | `bulk/639-dtc.txt` |
| `4k dtc.lua.txt` | `bulk/4k-dtc.txt` |

### Suites

| Original | New path |
|---|---|
| `strong.txt` | `suites/strong.lua` |
| `strong2.txt` | `suites/strong2.lua` |
| `test.txt` | `suites/test.lua` |
| `api_surface.lua.txt` | `suites/api_surface.lua` |
| `sample.functions.lua.txt` | `suites/sample.functions.lua` |
| `c1.lua` | `suites/obf-stability-v5.lua` |
| `voidbenchmark.lua` | `suites/voidbenchmark.lua` |
| `AntiTamper2.lua` | `suites/antitamper2.lua` |

### Dumps, by obfuscator

| Original | New path |
|---|---|
| `25ms_antitamper-2.lua` | `dumps/25ms/v2.lua` |
| `25ms_antitamper2.lua` | `dumps/25ms/v2-alt.lua` |
| `antilua_antitamper-v14.0.lua` | `dumps/antilua/v14.0.lua` |
| `AZTMoonv1.0.3.txt` | `dumps/aztmoon/v1.0.3.txt` |
| `antitamper_aztmoon109.luau.txt` | `dumps/aztmoon/v109.txt` |
| `centurion_antitamper-26.2.lua` | `dumps/centurion/v26.2.lua` |
| `flowvm_antitamper-v14.0.lua` | `dumps/flowvm/v14.0.lua` |
| `goofyscator_antitamper-v13.3.lua` | `dumps/goofyscator/v13.3.lua` |
| `goofyscator_antitamper-v14.lua` | `dumps/goofyscator/v14.lua` |
| `goofy.lua.txt` | `dumps/goofyscator/goofy.txt` |
| `HoneyLUA v1.103 antitamper.txt` | `dumps/honeylua/v1.103.txt` |
| `antitamper_honeylua.luau.txt` | `dumps/honeylua/v1.103-deobf.txt` |
| `KeyForge Anti Tamper.lua (2).txt` | `dumps/keyforge/antitamper.txt` |
| `lhex_antitamper.lua` | `dumps/lhex/antitamper.lua` |
| `LuaWarden_antitamper-main.lua` | `dumps/luawarden/main.lua` |
| `Luraph v14.7 anti tamper.txt` | `dumps/luraph/v14.7.txt` |
| `Luraph151AntiTamper.lua` | `dumps/luraph/v15.1.lua` |
| `luraph152antitamper.lua` | `dumps/luraph/v15.2.lua` |
| `Luraphfakeversion.txt` | `dumps/luraph/fake-version.txt` |
| `luraph.lua.txt` | `dumps/luraph/fragment.txt` |
| `Mercury_antitamper-v4.4.lua` | `dumps/mercury/v4.4.lua` |
| `mercury_antitamper-v4.3.lua` | `dumps/mercury/v4.3.lua` |
| `mercury4_4.lua` | `dumps/mercury/v4.4-alt.lua` |
| `mercury_antitamper.lua.txt` | `dumps/mercury/fragment.txt` |
| `nnrsqqj.txt` | `dumps/nnrsqqj/deobfuscated.txt` |
| `obscura anti tamper.lua.txt` | `dumps/obscura/antitamper.txt` |
| `polsec_antitamper.lua` | `dumps/polsec/antitamper.lua` |
| `Polsec-Anti-Tamper.txt` | `dumps/polsec/antitamper-alt.txt` |
| `snowveil_antitamper-v4.lua` | `dumps/snowveil/v4.lua` |
| `snowveil38_antitamper.lua` | `dumps/snowveil/v38.lua` |
| `soteria_antitamper-v7.lua` | `dumps/soteria/v7.lua` |
| `soteria anti tamper.lua (1) (1).txt` | `dumps/soteria/deobfuscated.txt` |
| `terminus_antitamper.lua` | `dumps/terminus/antitamper.lua` |
| `voltfuscator_antitamper-8.1.lua` | `dumps/voltfuscator/v8.1.lua` |
| `lynd.lua` | `dumps/voltfuscator/v78-lynd.lua` |
| `wynfuscate_antitamper-v5.lua` | `dumps/wynfuscate/v5.lua` |
| `wrdantitamper.lua` | `dumps/wrd/antitamper.lua` |
| `Wyn anti tamper.txt` | `dumps/wyn/antitamper.txt` |
| `Wyn v4 anti tamper 🔓.txt` | `dumps/wyn/v4.txt` |

### Dumps, unidentified provenance

These had a version or an author but no obfuscator name.

| Original | New path |
|---|---|
| `anti tamper.txt` | `dumps/unidentified/anti-tamper.txt` |
| `anti tamper-1.txt` | `dumps/unidentified/anti-tamper-1.txt` |
| `anti.txt` | `dumps/unidentified/anti.txt` |
| `anti_tamper_all_layers.luau.txt` | `dumps/unidentified/all-layers.txt` |
| `antitamper.lua` | `dumps/unidentified/antitamper-loadstring.txt` |
| `antitamper.lua_3_1_2.txt` | `dumps/unidentified/orvyn-3.1.2.txt` |
| `antitamper_aiden.luau.txt` | `dumps/unidentified/aiden.txt` |
| `antitamper_luauarmour.luau.txt` | `dumps/unidentified/luauarmour.txt` |
| `antitamper_luavex25.luau.txt` | `dumps/unidentified/luavex25.txt` |
| `antitamper_luavm.luau.txt` | `dumps/unidentified/luavm.txt` |
| `antitamper_xngot.luau.txt` | `dumps/unidentified/xngot.txt` |
| `luavex_DTC.txt` | `dumps/unidentified/luavex-dtc.txt` |
| `luaq anti tamper.txt` | `dumps/unidentified/luaq-anti-tamper.txt` |
| `vanta anti tamper.txt` | `dumps/unidentified/vanta.txt` |
| `v1 (from poiuytr).txt` | `dumps/unidentified/v1-poiuytr.txt` |
| `v2.txt` | `dumps/unidentified/v2.txt` |
| `8msx_anti_tampeerrrrrrr.txt` | `dumps/unidentified/8msx.txt` |
| `100percent im cooked dtc.txt` | `dumps/unidentified/100percent.txt` |
| `hi.lua` | `dumps/unidentified/hi.lua` |
| `script.lua` | `dumps/unidentified/azt-service-loader.lua` |
| `ercveil.lua` | `dumps/unidentified/ercveil.lua` |
| `best.lua` | `dumps/unidentified/best.lua` |
| `reconstructed_v.lua` | `dumps/unidentified/reconstructed-v.lua` |
| `message.txt` | `dumps/unidentified/message.txt` |
| `message(1).txt` | `dumps/unidentified/message-1paren.txt` |
| `message-1.txt` | `dumps/unidentified/message-a.txt` |
| `message-3.txt` | `dumps/unidentified/message-3.txt` |
| `message-4.txt` | `dumps/unidentified/message-4.txt` |
| `message1.txt` … `message12.txt` | `dumps/unidentified/message-1.txt` … `-12.txt` |
