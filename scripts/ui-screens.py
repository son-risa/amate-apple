#!/usr/bin/env python3
"""Turns the attachments of the UI test (exported with `xcresulttool export attachments`) into
the ui-screens artifact: <screen>.png, <screen>.txt (the accessibility tree), <screen>.labels.txt
(each label once, in order) and english.txt, which counts per screen the labels that are still
English and the labels that say QM.

A label is split into parts where VoiceOver joins them ("、") and where qm does (", ", " · "),
and counts as English when one of its parts has Latin letters, no Japanese, and is not data:
text that scripts/fake-qm-server.py returns (unless it is also a key of the string catalog, as
the server's "Personal" is), a product or service name, a file size or an email address. So
"Notes, 未読, Needs attention" counts. The app's own label and single-word image labels (symbol
and asset names, or the system's description of a symbol) are left out.

Usage: scripts/ui-screens.py <exported attachments dir> <output dir>
       scripts/ui-screens.py <output dir>   (counts again from the trees already there)
"""
import ast
import json
import re
import shutil
import sys
from pathlib import Path

# xcresulttool names a file after the attachment, with "_<n>_<UUID>" and the extension of its type.
NAME = re.compile(r"^(.+?)(?:\.(?:png|txt))?_\d+_[0-9A-F-]{36}")
LABEL = re.compile(r"(?:label|placeholderValue): '(.*?)'(?=,\s|\s*$)")
ELEMENT = re.compile(r"^\W*(\w+),")
JAPANESE = re.compile(r"[぀-ヿ㐀-鿿ｦ-ﾟ]")
LATIN = re.compile(r"[A-Za-z]")
# Names and terms shown as they are in Japanese too.
NAMES = {"AMATE", "Slack", "Gmail", "GitHub", "Notion", "Google Workspace", "ChatGPT", "Claude", "Webhook"}
SIZE = re.compile(r"^\d+(?:\.\d+)? (?:bytes|KB|MB|GB)$")
EMAIL = re.compile(r"^[\w.+-]+@[\w-]+(?:\.[\w-]+)+$")
SEPARATORS = ("、", ", ", " · ")
FAKE_SERVER = Path(__file__).resolve().parent / "fake-qm-server.py"
CATALOG = Path(__file__).resolve().parent.parent / "Amate/Localizable.xcstrings"


def fake_strings() -> set[str]:
    tree = ast.parse(FAKE_SERVER.read_text())
    found = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Constant) and isinstance(node.value, str):
            found.add(node.value)
            # Message bodies are Markdown; their lines and sentences show on their own.
            for line in node.value.splitlines():
                found.add(line.strip())
                found.add(re.sub(r"^(?:\d+\.|[-*>])\s+", "", line.strip()))
    # A string the app also translates is copy when it shows in English, not data.
    keys = set(json.loads(CATALOG.read_text())["strings"])
    return {s for s in found if s and s not in keys}


def english(text: str) -> bool:
    return bool(LATIN.search(text)) and not JAPANESE.search(text)


def is_data(text: str, fake: set[str]) -> bool:
    # Skills are shown as slash commands.
    return bool(
        text in fake or text in NAMES or SIZE.match(text) or EMAIL.match(text)
        or (text.startswith("/") and text[1:] in fake)
    )


def shows_english(text: str, fake: set[str]) -> bool:
    if is_data(text, fake):
        return False
    for sep in SEPARATORS:
        if sep in text:
            return any(shows_english(part, fake) for part in text.split(sep))
    return english(text)


def labels_of(tree: Path, counted_only: bool) -> list[str]:
    labels = []
    for line in tree.read_text().splitlines():
        kind = ELEMENT.match(line.replace("Optional(Attributes: ", ""))
        for m in LABEL.finditer(line):
            label = m.group(1).strip()
            if counted_only and kind and (
                kind.group(1) == "Application" or (kind.group(1) == "Image" and " " not in label)
            ):
                continue
            labels.append(label)
    return [label for label in dict.fromkeys(labels) if label]


def count(out: Path) -> None:
    fake = fake_strings()
    rows, details = [], []
    for tree in sorted(out.glob("[0-9]*.txt")):
        if tree.name.endswith(".labels.txt"):
            continue
        screen = tree.stem
        (out / f"{screen}.labels.txt").write_text("\n".join(labels_of(tree, False)) + "\n")
        labels = labels_of(tree, True)
        shown = [label for label in labels if shows_english(label, fake)]
        qm = [label for label in labels if "QM" in label]
        rows.append(f"{screen}\t{len(shown)}\t{len(qm)}")
        details += [f"## {screen}"] + [f"en\t{label}" for label in shown] + [f"qm\t{label}" for label in qm] + [""]

    report = ["screen\tenglish\tqm"] + rows + [""] + details
    (out / "english.txt").write_text("\n".join(report))
    print("\n".join(["screen\tenglish\tqm"] + rows))


def main() -> None:
    if len(sys.argv) == 2:
        count(Path(sys.argv[1]))
        return
    source, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    for test in json.loads((source / "manifest.json").read_text()):
        for item in test.get("attachments", []):
            exported = item["exportedFileName"]
            match = NAME.match(item.get("suggestedHumanReadableName", ""))
            name = match.group(1) + Path(exported).suffix if match else exported
            shutil.copy(source / exported, out / name)
    count(out)


if __name__ == "__main__":
    main()
