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
| `dumps/luraph/fragment.txt` | two concatenated chunks (`)(...)()` then a second `print`) |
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

## 3a. Second import round

A later drop added 43 files. Nineteen were re-downloads of files already here and
were removed; the remaining 24 are genuinely new and kept.

### Re-downloads removed (19)

Byte-identical to an existing file: `25ms_antitamper-2(1).lua`,
`Mercury 4.4 AT.lua` (= `anti tamper.txt`), `Wyn_anti_tamper.txt`,
`antilua_antitamper-v14.0(1).lua`, `centurion_antitamper-26.2(1).lua`,
`flowvm_antitamper-v14.0(1).lua`, `goofyscator_antitamper-v14(1).lua`,
`lhex_antitamper(1).lua`, `luaq_anti_tamper.txt`, `mercury_antitamper-v4.3.lua.txt`,
`polsec_antitamper(1).lua`, `snowveil_antitamper-v4(1).lua`,
`soteria_anti_tamper.lua_1.txt`, `soteria_anti_tamper.lua_1_1.txt`,
`voltfuscator_antitamper-8.1(1).lua`, `wrdantitamper(1).lua`,
`wynfuscate_antitamper-v5(1).lua`, `HoneyLUA_v1.103_antitamper.lua`,
`luraph14.7antitamper.txt`.

Note the trailing `(1)` convention: the downloader appends it rather than
overwriting, so these pile up as apparent new files.

### New files fixed

- `antitamper.lua_3_1_2.txt` — the first line was a deobfuscator banner
  ("This file is was deobfuscated by Montaser") sitting outside a comment. It
  now has `-- ` prefixed and parses.

### New files that cannot parse, and why

| File | Reason |
| --- | --- |
| `dumps/unidentified/message-5.txt` | Uses `goto`/`::label::` (16 occurrences), which **do not exist in Luau** — verified with a three-line test script. Its eight sibling `messageN.txt` files contain no `goto` and all parse, so this one was deobfuscated against the wrong target. |
| `dumps/unidentified/luavex-dtc.txt` | Mixes Luau bitwise operators (`&`, `<<`, `>>`, `|`) with the Lua 5.1 `~` operator inside a single expression on line 22 — no single parser accepts the file. |
| `dumps/mercury/fragment.txt` | A deobfuscated fragment: `entry(...)` calls `main(...)` where `main` is a parameter, which Luau rejects as using `...` outside a vararg function. The script is cut off mid-file. |

## 3b. Repository reorganisation

525 files sat in the repository root. They are now grouped by purpose, and the
anonymous ones were renamed after what they test.

```
dtc_merged.lua      the merged suite (only maintained DTC script)
probes/   430       individual probes, grouped by subject
dumps/     76       deobfuscated anti-tamper, grouped by obfuscator
suites/     8       larger hand-written multi-check suites
tests/      1       identity / game / job-id / rig suite
bulk/       3       machine-generated mega-collections (excluded from merge)
tools/      1       obfuscator fingerprint scanner
docs/       5       this log, the merge log, the file map, inventory notes
```

All moves were done with `git mv`, so `git log --follow` still traces each file.
[FILEMAP.md](FILEMAP.md) records where every original name went.

### How the anonymous probes were classified

The 425 `shitN` / `tNNN` / `randomN` files were named by a download counter and
carried no meaning. Each was read and filed by the most distinctive API it
exercises, scored by *earliest occurrence in the file*. Buckets above 24 files
were chunked (`clone-1`, `clone-2`, `global-presence-1` … `-5`) purely so no
folder is unreadably long.

Two buckets stay honest catch-alls rather than pretending to precision:
`probes/stdlib/global-presence/` (probes that only assert a global exists) and
`probes/misc/` (29 files with nothing distinctive enough to classify).

### Known limitation

The classification is mechanical. A probe filed under `probes/clock/` because it
calls `GetServerTimeNow` may also touch Vector3 or cloning; the folder records
the *first* thing it tests, not everything it tests. For anything that matters,
read the file — it is short by design.

## 4. The merged suite

`../dtc_merged.lua` is the single consolidated script. See `dtc_merged.md` for the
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

## 5. Importing the `local-updates` branch

That branch was cut from `3520583`, which predates the reorganisation, so a
plain diff against `main` shows every file as both moved and changed. The real
content was isolated by diffing the branch against **its own base**.

It added 114 files. Comparing blob hashes against `main` showed:

| | |
| --- | --- |
| byte-identical to something already on `main` | 71 |
| duplicate of another file within the same drop | 4 |
| genuinely new content | **39** |

The 71 re-downloads were dropped rather than re-added — that is what all the
`(1)` / `(2)` / `(3)` name suffixes were.

The 39 new files were renamed to match the existing convention
`dumps/<obfuscator>/<version>.<ext>` instead of keeping download names.
Every rename is deterministic from the file's contents: a `DETECT_MESSAGE`, a
`VERSION` string, or a deobfuscation credit line.

Four of them are **not anti-tamper dumps** and were filed under `tools/dumps/`
rather than `dumps/`, because `dumps/` is meant to hold deobfuscated
anti-tamper implementations:

| File | What it actually is |
| --- | --- |
| `message-9-lune-emulator.txt` | a Lune-based Roblox API dump emulator |
| `ig67-obfuscator.zip` | Python source for the `ig67` obfuscator |
| `obscura_anti_http.py` | Obscura's HTTP/beacon analysis engine |
| `4p5f0s8-env-guard.txt` | a small `_ENV` guard, no obfuscator attribution |

After the import: **0 duplicate content groups** across the whole repository,
and all 39 new files parse.

One rename had to avoid a collision: the drop's `message (1).txt` first landed
on `dumps/unidentified/message-a.txt`, which already held an unrelated file, and
overwrote it. The original was restored from git and the new file became
`message-p.txt`. Destination names are now checked against the existing tree,
not just against each other.
