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
| `tools/` | obfuscator fingerprint scanner |
