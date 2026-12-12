#!/usr/bin/env python3
"""
genrand.py — generate cryptographically unpredictable random strings.

Source of randomness: Python's `secrets` module, which reads from the
operating system's CSPRNG. On Linux that's getrandom()/urandom, which the
kernel seeds from hardware events (interrupt timing, device jitter, etc.)
and continuously re-seeds. This is the correct primitive for keys, tokens,
nonces, salts, and passwords.

NEVER use the `random` module for anything security-related.
"""

import argparse
import os
import secrets
import sys
from pathlib import Path

# A–Z a–z 0–9  → 62 symbols
ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789"

# Enforced minimum: 32 chars * log2(62) ≈ 190.5 bits of entropy.
# That's well above the ~128-bit security level, so brute force is hopeless.
MIN_LENGTH = 32


def generate(length: int, alphabet: str = ALPHABET) -> str:
    # secrets.choice is uniform over the alphabet and drawn from the OS CSPRNG.
    return "".join(secrets.choice(alphabet) for _ in range(length))


def atomic_write(path: Path, text: str) -> None:
    """Write text to path atomically with 0600 perms, creating parents."""
    if path.parent and str(path.parent) not in ("", "."):
        path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(path.name + ".tmp." + secrets.token_hex(4))
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(text)
            f.flush()
            os.fsync(f.fileno())
        os.replace(tmp, path)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def main() -> int:
    p = argparse.ArgumentParser(
        description="Generate a cryptographically unpredictable random string."
    )
    p.add_argument(
        "-l", "--length", type=int, required=True,
        help=f"number of characters to generate (minimum {MIN_LENGTH})",
    )
    p.add_argument(
        "-o", "--output", default=None,
        help="file to write to, e.g. 'test/test-1' or 'test-3'. "
             "Parent directories are created as needed. "
             "If omitted, the string is printed to stdout.",
    )
    p.add_argument(
        "--hex", action="store_true",
        help="use hex alphabet (0-9a-f) instead of A-Za-z0-9",
    )
    args = p.parse_args()

    if args.length < MIN_LENGTH:
        p.error(f"--length must be at least {MIN_LENGTH} (got {args.length})")

    alphabet = "0123456789abcdef" if args.hex else ALPHABET
    s = generate(args.length, alphabet)

    if args.output:
        path = Path(args.output)
        atomic_write(path, s + "\n")
        bits = args.length * (4 if args.hex else 6.0)  # rough entropy display
        print(f"Wrote {args.length} chars (~{bits:.0f} bits) to {path}",
              file=sys.stderr)
    else:
        print(s)
    return 0


if __name__ == "__main__":
    sys.exit(main())