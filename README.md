# anti-tamper

Roblox DTC (Detect The Cheat) probes and deobfuscated obfuscator anti-tamper
dumps, consolidated into one runnable suite.

**Start here:** [`dtc_merged.lua`](dtc_merged.lua) — 227 checks in 22 groups.

```lua
loadstring(readfile("dtc_merged.lua"))()
```

Prints `pass` when nothing failed, `dtc` when at least one check failed.

## Contents

| | |
|---|---|
| [`docs/README.md`](docs/README.md) | overview, folder layout, how the suite behaves |
| [`docs/dtc_merged.md`](docs/dtc_merged.md) | what each group checks, what was left out and why |
| [`docs/CLEANUP.md`](docs/CLEANUP.md) | duplicates removed, broken files, with evidence |
| [`docs/FILEMAP.md`](docs/FILEMAP.md) | where every original filename went |
| `probes/` | 430 individual DTC probes, grouped by subject |
| `dumps/` | 76 deobfuscated anti-tamper implementations, by obfuscator |
| `suites/` | 8 larger hand-written multi-check suites |
| `tests/` | the identity/game/job-id/rig test suite |
| `bulk/` | 3 machine-generated mega-collections (excluded from the merge) |
| `tools/` | obfuscator fingerprint scanner, and the WindUI runner |
| [`scripts.txt`](scripts.txt) | the 439 scripts the runner executes |

## Running everything: `tools/dtc_runner.lua`

`dtc_merged.lua` is the merged suite. If you want to run the *individual*
files and see which ones pass, use the runner. It is a WindUI window that
executes every path in `scripts.txt` and writes:

```
results.txt          probes/misc/09.lua passed
                     probes/misc/11.lua failed
results_detail.txt   why each one got that verdict
```

Put `dtc_runner.lua` and `scripts.txt` in your executor's workspace folder and
execute the runner. An executor cannot walk a GitHub repository, so the list of
files has to be supplied — that is what `scripts.txt` is. Regenerate it after
adding or removing files:

```sh
find probes suites tests -name '*.lua' | sort > scripts.txt
```

Before deleting anything a run marks `failed`, read
[`docs/CLEANUP.md`](docs/CLEANUP.md): a probe reporting `dtc` on a modified
client is the probe working, not the file breaking. The runner never deletes or
moves anything itself.
