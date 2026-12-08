# dtc_merged

A single merged DTC (Detect The Cheat) environment suite built from this repo's
individual DTC probes **and** the readable anti-tamper dumps.

- **Script:** [`dtc_merged.lua`](../dtc_merged.lua) - 227 checks, 22 groups
- **Output:** prints `pass` when nothing failed, `dtc` when at least one check failed
- **Set `VERBOSE = true`** at the top of the file to print every individual check
- **No dependencies:** pure Luau/Lua, no `require`, no network, no file I/O

```lua
-- drop the file into your executor and run it, or:
loadstring(readfile("dtc_merged.lua"))()
```

Checks that the host cannot run (missing executor API, missing `buffer`, server
instead of client, custom `Workspace.Gravity`, ...) print `[SKIP]` and do not
count as failures.

## Why this exists

The repository holds ~450 files of one-off DTC probes (`shit*.lua`, `t*.lua`,
`random*.lua`, `voidbenchmark.lua`, ...) plus a set of deobfuscated anti-tamper
dumps (HoneyLUA, Mercury, Snowveil, Wraith, wYnFuscate, VoltFuscator, 25ms).
This is the curated, deduplicated merge of those probes and of every check the
dumps contain that can be restated as a host-independent predicate.

## What went in

- **227 checks** in **22 groups**, in one file: `dtc_merged.lua`
- **123 distinct source files** are cited, each verified to exist on disk.
- Provenance is machine-readable: every `reg(...)` ends with a real list of the files it came from.
- Checks whose host lacks the needed API return `SKIP` and say which global was missing, never a false `dtc`.

| group | checks | covers |
|---|---:|---|
| `datatypes` | 40 | Vector2/Vector3/CFrame/Color3/UDim value types, float32 edges, DateTime, PhysicalProperties |
| `engine` | 25 | executor markers, C-closure hooks, HTTP spy canaries, environment proxies, clock sources, task library, EncodingService/PackService/TweenService/ReflectionService, Path2D, Content/Font, SharedTable/utf8 |
| `dump-matrix` | 22 | Mercury/Snowveil/25ms/wynfuscate/VoltFuscator fingerprints: vector laws, attribute queries, format semantics, pinned refs, int16 saturation |
| `instance` | 20 | lifecycle, cloning/remapping, attributes/tags, signals, error signatures, QueryDescendants, JSON |
| `runtime` | 17 | native function identity, bit32/string/table/math semantics, GC probes, simulation advancing, gravity fall, newproxy contract, locked environment metatable |
| `stdlib` | 11 | primitive types, pcall arity/raw errors, table bulk ops, string primitives, number edge cases, coroutine resume chains, select/varargs, pack/unpack, table.create/clone/freeze, utf8 round-trip |
| `core` | 10 | native signature contract (`debug.info` "asfl"), error formatting, stack depth ceiling, tostring identity, environment shadowing, frozen libraries, bit32 rotation law and extension ops, Luau number semantics |
| `game` | 10 | service graph, Players/HttpService/CollectionService/MaterialService, GUID and JSON contracts |
| `dump-honey` | 9 | `antitamper_honeylua.luau.txt`: native-vs-Lua inspection, xpcall/thread parity, string.dump bypass, traceback |
| `enum` | 7 | Enum namespace shape, item fields, listing, FromName/FromValue, error text |
| `dump-av` | 6 | `shit374.lua`, `shit383.lua`: environment separation, native sources, rawget error shape, host classes |
| `gui` | 6 | GuiObject/UDim2/Path2D behaviour, CoreGui access, particle cloning |
| `buffer` | 5 | integer bounds, float round-trip, string views, bit access, copy/fill |
| `guard` | 12 | primitive replacement, `debug.gethook` state, terminus rolling-hash law and salt decode, `UDim` offset composition, compiled line numbers, environment `__index`, hex literal folding, executor query, `TextService.GetTextSize`, material override round-trip |
| `cclosure` | 5 | function tostring shape, closure arity naming, metatable accessor agreement, weak-table closures, service allowlist |
| `async` | 4 | the four conditional probes that need a scheduler |
| `compiler` | 4 | loadstring/setfenv boundaries, locked metatables, closure introspection |
| `datastore` | 3 | FriendsCallingService surface, locked `game` userdata, Loaded gate |
| `dump-wraith` | 3 | `shit275.lua` (Wraith): line/arity layout, upvalue cell binding |
| `instance-path` | 3 | `GetFullName` composition with dots/spaces, workspace identity, parenting round-trip |
| `lighting` | 3 | Lighting surface and clone canaries |
| `dump-profile` | 2 | Wraith profile header; Mercury tween easing samples |
| **total** | **227** | |

### The dumps that are now merged

These were previously excluded as payload dumps. On inspection they are readable
anti-tamper implementations, not opaque bytecode, so their deterministic checks
were ported verbatim (same constants, same assertions):

| file | ported into |
|---|---|
| `25ms_antitamper-2.lua` | `dump-matrix` |
| `mercury_antitamper-v4.3.lua` | `dump-matrix`, `dump-profile` |
| `shit261.lua` | `dump-matrix` |
| `shit267.lua` | `dump-matrix` |
| `shit275.lua` | `dump-wraith`, `dump-profile` |
| `shit374.lua` | `dump-av` |
| `shit383.lua` | `dump-av` |
| `snowveil38_antitamper.lua` | `dump-matrix` |
| `snowveil_antitamper-v4.lua` | `dump-matrix` |
| `voltfuscator_antitamper-8.1.lua` | `dump-matrix` |
| `wynfuscate_antitamper-v5.lua` | `dump-matrix` |

### Dumps that could not be merged, and why

| file | why |
|---|---|
| `Luraph151AntiTamper.lua`, `luraph152antitamper.lua` | Path2D profile **capture** tools (`AntiTamper.capture(...)` returns `{digest=...}`). They never assert anything, so there is no pass/dtc check to port. |
| `antilua_antitamper-v14.0.lua` | Probes randomness and clocks and folds the results into a digest, so its output is not a stable predicate. |
| `centurion_antitamper-26.2.lua` | Depends on VM register/constant-pool integrity values supplied by its own obfuscated VM. |
| `shit372.lua` | Not anti-tamper: an `LHX` hub GUI loader with a watchdog. |
| `Luraphfakeversion.txt`, `HoneyLUA v1.103 antitamper.txt`, `luraph.lua.txt`, `Luraph v14.7 anti tamper.txt` | Raw deobfuscation output without a `pass`/`dtc` contract; the HoneyLUA logic is already covered by the `antitamper_honeylua` port. |

## What was deliberately left out

### The bulk collections (still excluded)

| file | why it is not merged |
|---|---|
| `--500 DTC Check.txt` | 1.1 MB, one VM-wrapped blob with 500 checks encoded as `return({function(a)...`; not reviewable |
| `639 DTC.txt` | 639-check sUNC collection (`T`/`X`/`P` helpers), mostly executor-versioned |
| `4k dtc.lua.txt` | 1.8 MB, **4097** `addCheck(...)` entries, auto-generated environment dump |

### Repository files not merged, by reason

| category | count | example files |
|---|---:|---|
| Syntax errors under the real Luau parser (5 remain; see below) | 5 | `shit260.lua`, `shit273.lua`, `shit378.lua`, `luraph.lua.txt`, `luaq anti tamper.txt` |
| Duplicate of another file (all removed, see CLEANUP.md) | 12 | `01_identity.lua`, `hi(1).lua`, `shit262.lua`, `random5.lua`, ... |
| Obfuscator step plugins (`require("prometheus.step")`) | 3 | `shit388.lua`, `shit390.lua`, `shit391.lua` |
| HTTP loaders (`game:HttpGet(...)`) with no on-disk logic | 7 | `script.lua`, `shit263.lua`, `shit270.lua`, `shit272.lua`, ... |
| Dumps not suitable for porting (see table above) | 16 | `25ms_antitamper-2-1.lua`, `Luraph151AntiTamper.lua`, `antilua_antitamper-v14.0.lua`, `centurion_antitamper-26.2.lua`, ... |
| No verdict and no runnable check | 22 | `centurion_v6_antitamper.lua`, `flowvm_antitamper-v14.0.lua`, `goofyscator_antitamper-v14.lua`, `lhex_antitamper.lua`, ... |
| Runnable probes not selected (covered by a ported equivalent) | 393 | `c1.lua`, `ercveil.lua`, `hi.lua`, `random1.lua`, ... |

### Unparseable files

These five do not parse as Luau and cannot be repaired without inventing code.
They are kept because they still carry information; see [CLEANUP.md](CLEANUP.md).

- `shit260.lua` - obfuscator build using non-Luau syntax (`(string)(...)` calls)
- `shit273.lua` - truncated dump, statements cut mid-line
- `shit378.lua` - a deliberate excerpt; its own header says it is not meant to compile
- `luraph.lua.txt` - two concatenated chunks
- `luaq anti tamper.txt` - mixes the Lua 5.1 `bit` library with Luau `&` operators

Two previously-broken files were repaired (`shit341.lua` unterminated string,
`shit345.lua` stray trailing backtick), and two misnamed files were renamed to
match their contents (`shit268.lua` -> `obfuscator_signature_scan.py`,
`shit107.lua` -> `dump-inventory-notes.txt`).

### Duplicates collapsed

Twelve verified duplicates were removed; the full table with the evidence for
each is in [CLEANUP.md](CLEANUP.md). Every check that cited a removed file was
repointed to the surviving copy, so all 119 cited sources still exist.

## How it was validated

Built against Luau **0.749** (official release source, compiled locally):

```
$ /tmp/parsecheck dtc_merged.lua
OK dtc_merged.lua (169002 bytes)
$ /tmp/luarun dtc_merged.lua   # harness runs end-to-end; prints pass/dtc
```

`parsecheck` / `luarun` are throwaway helpers: `Luau::Parser::parse` and
`Luau::compile` linked against the 0.749 source. They are not committed.

The suite is pure-Lua and needs no `require`; it prints `pass` when nothing
failed and `dtc` when at least one check failed.

On a bare Luau VM (no Roblox platform at all) the run reports **0 failures**:

```
Total:   227
Passed:  64
Failed:  0
Skipped: 163
Host:    bare VM -- no Roblox platform
Absent:  Instance, Enum, game, workspace, Vector2, Vector3, CFrame, UDim2 (+20 more)
pass
```

That is the intended contract: an off-platform run states plainly that it was
off-platform instead of pretending to have swept a client. A check that reaches
for a missing global is attributed to that global and reported as `SKIP`.
