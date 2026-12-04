#!/usr/bin/env python3
"""Generate a persistent OCR service key in an existing Compose .env file."""

from __future__ import annotations

import argparse
import os
from pathlib import Path
import re
import secrets
import tempfile

KEY_LINE = re.compile(
    r"^[ \t]*(?:export[ \t]+)?OCR_SERVICE_KEY[ \t]*=[ \t]*(?P<value>[^\r\n]*)(?P<ending>\r\n|\n|\r)?$"
)
PLACEHOLDERS = {"", "change-this-shared-key", "changeme", "change-me", "replace-me"}


def has_real_key(value: str) -> bool:
    normalized = value.strip()
    if normalized.startswith(("\"", "'")) and normalized[-1:] == normalized[:1]:
        normalized = normalized[1:-1].strip()
    elif " #" in normalized:
        normalized = normalized.split(" #", 1)[0].strip()

    lowered = normalized.lower()
    is_placeholder = lowered in PLACEHOLDERS or lowered.startswith(("change-this-", "replace-this-"))

    return bool(normalized) and not normalized.startswith("#") and not is_placeholder


def write_atomically(path: Path, content: str) -> None:
    descriptor, temporary_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    try:
        os.fchmod(descriptor, 0o600)
        with os.fdopen(descriptor, "w", encoding="utf-8", newline="") as output:
            output.write(content)
        os.replace(temporary_name, path)
    except BaseException:
        try:
            os.unlink(temporary_name)
        except FileNotFoundError:
            pass
        raise


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--env-file", type=Path, required=True, help="Existing, untracked Compose .env file")
    env_file = parser.parse_args().env_file

    if not env_file.is_file():
        print("Compose .env is missing; configure it first. No file was created.")
        return 2
    if env_file.is_symlink():
        print("Refusing to replace a symlinked .env file. No file was changed.")
        return 2

    with env_file.open("r", encoding="utf-8", newline="") as source:
        original = source.read()

    lines = original.splitlines(keepends=True)
    matches = [(index, KEY_LINE.match(line)) for index, line in enumerate(lines)]
    matches = [(index, match) for index, match in matches if match is not None]

    if len(matches) > 1:
        print("Multiple OCR_SERVICE_KEY entries found; resolve them manually. No file was changed.")
        return 2
    if matches and has_real_key(matches[0][1].group("value")):
        print("OCR_SERVICE_KEY is already configured; it was left unchanged.")
        return 0

    key = secrets.token_hex(32)
    if matches:
        index, match = matches[0]
        ending = match.group("ending") or ""
        lines[index] = f"OCR_SERVICE_KEY={key}{ending}"
        updated = "".join(lines)
    else:
        separator = "" if not original or original.endswith(("\n", "\r")) else "\n"
        updated = f"{original}{separator}OCR_SERVICE_KEY={key}\n"

    write_atomically(env_file, updated)
    print("Generated OCR_SERVICE_KEY and stored it in .env (mode 0600). The key was not displayed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
