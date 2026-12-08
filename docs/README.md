# anti-tamper

A collection of Roblox "DTC" (Detect The Cheat) probes — small scripts that try to
catch an executor or an obfuscator lying about the environment — alongside
deobfuscated anti-tamper dumps from a number of commercial obfuscators.

Start with **`dtc_merged.lua`** in the repository root: one consolidated suite of
**227 checks in 22 groups**, assembled and deduplicated from everything here.

```lua
loadstring(readfile("dtc_merged.lua"))()
```

It prints `pass` when nothing failed and `dtc` when at least one check failed.
Set `VERBOSE = true` at the top of the file to print every individual check.

## Layout

```
dtc_merged.lua      the merged suite — the only maintained DTC script
probes/             individual DTC probes, grouped by what they test
dumps/              deobfuscated anti-tamper implementations, by obfuscator
suites/             larger hand-written multi-check suites
tests/              the identity/rig test suite
bulk/               machine-generated mega-collections (not merged)
tools/              scanner for obfuscator fingerprints
docs/               this file, the merge log, the cleanup log
```

| folder | files | what is in it |
|---|---:|---|
| `probes/` | 430 | one probe per file, grouped by subject (`clock`, `datatypes`, `physics`, `services`, `envlocking`, …) |
| `dumps/` | 76 | anti-tamper source from `25ms`, `antilua`, `centurion`, `honeylua`, `luraph`, `mercury`, `snowveil`, `soteria`, `terminus`, `voltfuscator`, and 37 of unknown provenance |
| `suites/` | 8 | `strong`, `strong2`, `obf-stability-v5`, `api_surface`, `voidbenchmark`, `antitamper2` |
| `tests/` | 1 | `dtc_test.lua` — identity, game, job-id and rig checks |
| `bulk/` | 3 | `500-dtc-check`, `639-dtc`, `4k-dtc` — deliberately excluded from the merge |
| `tools/` | 1 | `obfuscator_signature_scan.py` — scores a Lua file against obfuscator fingerprints |

`docs/` holds [`dtc_merged.md`](dtc_merged.md) (what is in each group of the
merged suite, what was left out and why) and [`CLEANUP.md`](CLEANUP.md)
(every duplicate removed, every broken file, with evidence).

## Reading the probe folders

Probes inside a topic folder are numbered (`01.lua`, `02.lua`, …). The numbers
are only a stable ordering — several of them are deliberate *parameter sweeps* of
one idea, not variations worth comparing. `probes/clock/wait-returns/` in
particular is one check run against a spread of `wait` durations; the probes in
`probes/cloning/clone-*/` differ mostly in which instance class they clone.

A folder named `<topic>/<name>-2`, `-3`, … means the bucket grew past 24 files
and was chunked to stay browsable; it does not imply a different kind of check.

Two folders are catch-alls and are labelled as such rather than pretending to be
precise: `probes/stdlib/global-presence/` (probes that only assert a global
exists) and `probes/misc/` (nothing distinctive enough to classify).

## How the suite behaves

- **No dependencies.** Pure Luau, no `require`, no network, no file I/O.
- **Skips instead of lying.** A check that needs something the host does not have
  reports `[SKIP]` and names what was missing. It never reports a false failure.
- **Provenance is recorded.** Each check carries the list of repository files it
  was ported from, and the runner prints that list when a check fails.
- **Honest off-platform.** On a bare Luau VM the suite reports 0 failures and
  says outright that no Roblox platform was present, rather than passing
  silently.

Validation runs against Luau 0.749. The `parsecheck` / `luarun` harness is built
from the official sources but not committed; the downloaded toolchain lives in
`.cache/`, which is git-ignored.
