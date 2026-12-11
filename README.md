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
| `probes/` | 430 individual DTC probes, grouped by subject (429 runnable; one 1 MB file is over the runner's size cap) |
| `dumps/` | 110 deobfuscated anti-tamper implementations, across 25 obfuscators |
| `suites/` | 8 larger hand-written multi-check suites |
| `tests/` | the identity/game/job-id/rig test suite |
| `bulk/` | 3 machine-generated mega-collections (excluded from the merge) |
| `tools/` | obfuscator fingerprint scanner, the WindUI runner, and source for tooling that is not an anti-tamper dump |
| [`scripts.txt`](scripts.txt) | manifest of the 439 scripts, used as an API-free fallback |

## Running everything: `tools/dtc_runner.lua`

`dtc_merged.lua` is the merged suite. If you want to run the *individual*
files and see which ones pass, use the runner. It is a WindUI window that
downloads and executes every probe in the repository and writes:

```
results.txt          probes/misc/09.lua passed
                     probes/misc/11.lua failed
results_detail.txt   why each one got that verdict
```

**Nothing to install.** Paste `tools/dtc_runner.lua` into your executor and run
it. Every probe is fetched over HTTPS from this repository as the run proceeds,
so there is no clone and no `scripts.txt` to manage. The file list comes from
GitHub's tree API in a single request; if that API is rate-limited the runner
downloads `scripts.txt` instead, which needs no API at all.

`scripts.txt` is kept in the repository for that fallback, and for offline use
(`SOURCE = "file"`). Regenerate it after adding or removing files:

```sh
find probes suites tests -name '*.lua' | sort > scripts.txt
```

Before deleting anything a run marks `failed`, read
[`docs/CLEANUP.md`](docs/CLEANUP.md): a probe reporting `dtc` on a modified
client is the probe working, not the file breaking. The runner never deletes or
moves anything itself.
