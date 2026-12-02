#!/usr/bin/env python3
"""Fails when a screen of the UI test shows more English than scripts/ui-english-ceiling.txt allows.

Reads english.txt from scripts/ui-screens.py. Each line of the ceiling file is
`<screen> <English labels at most> <QM labels at most>`; text after # is a comment, which is where
a QM label that cannot be fixed gets its reason. A screen missing from either file fails too, so
a screen that stops opening does not pass by showing nothing. Lower the ceiling when a screen
shows less English.

Usage: scripts/check-ui-english.py <ui-screens dir>/english.txt
"""
import sys
from pathlib import Path

CEILING = Path(__file__).resolve().parent / "ui-english-ceiling.txt"


def main() -> int:
    counts = {}
    for line in Path(sys.argv[1]).read_text().splitlines()[1:]:
        if not line.strip():
            break
        screen, english, qm = line.split("\t")
        counts[screen] = (int(english), int(qm))
    ceiling = {}
    for line in CEILING.read_text().splitlines():
        fields = line.split("#", 1)[0].split()
        if fields:
            ceiling[fields[0]] = (int(fields[1]), int(fields[2]))

    errors, lower = [], []
    for screen in sorted(ceiling.keys() | counts.keys()):
        if screen not in counts:
            errors.append(f"{screen}: not in english.txt (the screen did not open)")
        elif screen not in ceiling:
            errors.append(f"{screen}: no ceiling in {CEILING.name}")
        else:
            (en, qm), (max_en, max_qm) = counts[screen], ceiling[screen]
            if en > max_en:
                errors.append(f"{screen}: {en} English labels, ceiling {max_en}")
            if qm > max_qm:
                errors.append(f"{screen}: {qm} labels say QM, ceiling {max_qm}")
            if en < max_en or qm < max_qm:
                lower.append(f"{screen}\t{en}\t{qm}")
    if lower:
        print(f"Below the ceiling; lower {CEILING.name} to:")
        print("\n".join(lower))
    for e in errors:
        print(f"error: {e}", file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
