# Repository cleanup log

What was changed, why, and what was deliberately left alone. Every removal here
is backed by a check you can re-run; nothing was deleted on a hunch.

---

## 1. Duplicates removed

Verified by comparing **normalised code** (comments, blank lines and whitespace
stripped) rather than whole-file hashes, because several of these files differ
only in line endings.

| Removed | Surviving copy | Why |
| --- | --- | --- |
| `01_identity.lua` | `dtc_test.lua` | full subset — 0 lines not present in `dtc_test.lua` |
| `02_game.lua` | `dtc_test.lua` | full subset — 0 unique lines |
| `03_job_id.lua` | `dtc_test.lua` | full subset — 0 unique lines |
| `04_rig.lua` | `dtc_test.lua` | full subset — 0 unique lines |
| `hi(1).lua` | `hi.lua` | byte-identical |
| `random5.lua` | `shit259.lua` | identical apart from a trailing newline |
| `shit264.lua` | `shit273.lua` | byte-identical |
| `25ms_antitamper-2-1.lua` | `25ms_antitamper-2.lua` | byte-identical |
| `shit258.lua` | `shit375.lua` | byte-identical |
| `centurion_v6_antitamper.lua` | `shit385.lua` | byte-identical |
| `shit262.lua` | `Luraph v14.7 anti tamper.txt` | identical code |
| `shit373.lua` | `Luraph v14.7 anti tamper.txt` | identical code |

`01_identity.lua`–`04_rig.lua` were four stages of one script; `dtc_test.lua` is
the complete version and already covers every check they contain.

### Similar files that were **kept**

Line-overlap percentages are misleading on generated probes, so these were
diffed by hand and kept:

- **`shit54.lua`–`shit59.lua`, `shit102`–`shit106`, `shit114`–`shit118`, …** —
  these look ~91–96 % identical because the generated skeleton is shared, but
  each one probes a **different timing constant** (`task.wait(0.8)` vs `0.25` vs
  `0.35`). They are parameter sweeps, not duplicates.
- **`shit392.lua`** — superset of `Luraph v14.7 anti tamper.txt`; it adds 16
  lines wrapping the guarded source. Distinct.
- **`shit320.lua`** — recoded `strong2.txt`: same checks but reports via `print`
  instead of `error`. Distinct.

## 2. Broken files

### Fixed

| File | Problem | Fix |
| --- | --- | --- |
| `shit341.lua` | unterminated string literal (`print("not dtc)`) | closed the quote |
| `shit345.lua` | stray trailing backtick after the final `end` | removed it |

### Renamed (content was fine, filename lied)

| Was | Now | What it actually is |
| --- | --- | --- |
| `shit268.lua` | `obfuscator_signature_scan.py` | a Python 3 tool that scores Lua files against obfuscator fingerprints |
| `shit107.lua` | `dump-inventory-notes.txt` | plain-text notes, no code |

Both carried a `.lua` extension while being, respectively, Python and prose.

### Left in place, documented

These do not parse as Luau and cannot be repaired without inventing code. They
are kept because they still carry information, and each is labelled here rather
than silently deleted.

| File | Why it does not parse |
| --- | --- |
| `shit273.lua` | truncated dump — statements cut mid-line at 543, 552, 593, 1191 …; unrecoverable |
| `shit378.lua` | deliberate *excerpt*; its own header says "contextual and is not intended to compile by itself" |
| `shit260.lua` | obfuscator build using non-Luau syntax (`(string)(...)` calls); not valid Luau by design |
| `luraph.lua.txt` | two concatenated chunks (`)(...)()` then a second `print`) |
| `luaq anti tamper.txt` | mixes Lua 5.1 `bit` library with Luau `&` operators in the same `if/else` |

## 3. Readability

- Normalised **29 files** from CRLF to LF line endings.
- Reflowed the five minified probe bundles — `br.lua`, `im.lua`, `na.lua`,
  `np.lua`, `uh.lua` — from one-line blobs into indented, one-statement-per-line
  form. Verified equivalent: identical after stripping all whitespace, and all
  five still parse.
- `.gitignore` now excludes `.cache/` (the vendored Luau toolchain used for
  parse/run validation) and `out/`.

`obfuscator_signature_scan.py` and `hi.lua` remain minified/compressed by
nature; they are generator output, not hand-maintained code.

## 4. The merged suite

`dtc_merged.lua` is the single consolidated script. See `dtc_merged.md` for the
per-check breakdown. Recent changes:

- Every check now records **structured provenance** — a real list of source
  filenames instead of a comma-joined string. All 119 cited files were verified
  to exist on disk.
- Checks declare the platform globals they need (`reg(name, fn, sources,
  requires)`), and the runner rebinds each check to a guard environment that
  records which missing global it reached for. A check that needs the Roblox
  engine **skips and says why** instead of failing.
- On a bare VM the suite now reports **0 failures**. That is the acceptance
  criterion: a green run means "nothing was tampered with", and an off-platform
  run says so explicitly in the summary rather than pretending to pass.
