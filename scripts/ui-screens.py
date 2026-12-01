#!/usr/bin/env python3
"""Turns the attachments of the UI test (exported with `xcresulttool export attachments`) into
the ui-screens artifact: <screen>.png, <screen>.txt (the accessibility tree), <screen>.labels.txt
(each label once, in order) and english.txt, which counts per screen the labels with no Japanese
but some Latin letters, and the labels that say QM.

Usage: scripts/ui-screens.py <exported attachments dir> <output dir>
"""
import json
import re
import shutil
import sys
from pathlib import Path

# xcresulttool names a file after the attachment, with "_<n>_<UUID>" and the extension of its type.
NAME = re.compile(r"^(.+?)(?:\.(?:png|txt))?_\d+_[0-9A-F-]{36}")
LABEL = re.compile(r"(?:label|placeholderValue): '(.*?)'(?=,\s|\s*$)")
JAPANESE = re.compile(r"[぀-ヿ㐀-鿿ｦ-ﾟ]")
LATIN = re.compile(r"[A-Za-z]")


def main() -> None:
    source, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    for test in json.loads((source / "manifest.json").read_text()):
        for item in test.get("attachments", []):
            exported = item["exportedFileName"]
            match = NAME.match(item.get("suggestedHumanReadableName", ""))
            name = match.group(1) + Path(exported).suffix if match else exported
            shutil.copy(source / exported, out / name)

    rows, details = [], []
    for tree in sorted(out.glob("[0-9]*.txt")):
        if tree.name.endswith(".labels.txt"):
            continue
        screen = tree.stem
        labels = list(dict.fromkeys(
            m.group(1).strip() for line in tree.read_text().splitlines() for m in LABEL.finditer(line)
        ))
        labels = [label for label in labels if label]
        (out / f"{screen}.labels.txt").write_text("\n".join(labels) + "\n")
        english = [label for label in labels if LATIN.search(label) and not JAPANESE.search(label)]
        qm = [label for label in labels if "QM" in label]
        rows.append(f"{screen}\t{len(english)}\t{len(qm)}")
        details += [f"## {screen}"] + [f"en\t{label}" for label in english] + [f"qm\t{label}" for label in qm] + [""]

    report = ["screen\tenglish\tqm"] + rows + [""] + details
    (out / "english.txt").write_text("\n".join(report))
    print("\n".join(["screen\tenglish\tqm"] + rows))


if __name__ == "__main__":
    main()
