# anti-tamper

A collection of Roblox "DTC" (Detect The Cheat) probes — small scripts that try
to catch an executor or an obfuscator lying about the environment — alongside
deobfuscated anti-tamper dumps from a number of commercial obfuscators.

Start with **[`dtc_merged.lua`](dtc_merged.lua)**: one consolidated suite of
**215 checks in 21 groups**, assembled and deduplicated from the probes in this
repository.

```lua
loadstring(readfile("dtc_merged.lua"))()
```

It prints `pass` when nothing failed and `dtc` when at least one check failed.
Set `VERBOSE = true` at the top of the file to print every individual check.

## Documentation

| file | what it covers |
|---|---|
| [`dtc_merged.md`](dtc_merged.md) | the merged suite: what is in each group, what was merged, what was deliberately left out and why |
| [`CLEANUP.md`](CLEANUP.md) | the repository cleanup: every duplicate removed (with evidence), every broken file fixed or documented, readability changes |

## How the suite behaves

- **No dependencies.** Pure Luau, no `require`, no network, no file I/O.
- **Skips instead of lying.** A check that needs something the host does not have
  reports `[SKIP]` and names what was missing. It never reports a false failure.
- **Provenance is recorded.** Each check carries the list of repository files it
  was ported from, and the runner prints that list when a check fails.
- **Honest off-platform.** On a bare Luau VM the suite reports 0 failures and
  says outright that no Roblox platform was present, rather than passing
  silently.

Validation runs against Luau 0.749. The harness is a throwaway `parsecheck` /
`luarun` pair built from the official sources; it is not committed, and the
downloaded toolchain lives in `.cache/` which is git-ignored.

## About the probes

The repository is mostly one-off probes: `shit*.lua`, `t*.lua`, `random*.lua`
and similar, roughly 450 of them, each typically printing `dtc` or `ud`. Many are
near-identical parameter sweeps of a shared generated skeleton, so a high
line-overlap percentage between two of them usually means "same template,
different constant" rather than "duplicate". `CLEANUP.md` records which pairs
were verified duplicates and which were kept for exactly this reason.

The bulk collections — `--500 DTC Check.txt`, `639 DTC.txt` and
`4k dtc.lua.txt` — are deliberately **not** part of the merge: they are
multi-megabyte machine-generated blobs, not reviewable source.

## A note on the merged script

`dtc_merged.lua` is the only hand-maintained DTC script here. The individual
probes remain as the raw corpus it was built from, and are useful as reference
for how each obfuscator formats its checks. If you are looking for a specific
obfuscator's fingerprint, `dtc_merged.md` maps each dump file to the group it was
ported into.
