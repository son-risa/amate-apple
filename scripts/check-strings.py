#!/usr/bin/env python3
"""Checks Amate/Localizable.xcstrings against the strings the app shows.

Run after scripts/prepare-qm.sh. Keys are taken from string literals in Amate/*.swift, AmateMac/*.swift, AmateDesk/*.swift and in
Generated/qm/QM/*.swift where SwiftUI or the patched qm parts look them up. Fails when:
- fewer upstream keys have a Japanese translation than scripts/strings-floor.txt says;
- a key that shows "QM" lacks an en and a ja value that say AMATE instead;
- a ja value breaks the style rules (half-width brackets, a dash the English lacks, long vowels);
- a value has a different number of placeholders than its key;
- an amate key is also an upstream key, unless listed in SHARED;
- a usage description in project.yml has no ja value in Amate/InfoPlist.xcstrings.
Catalog keys found in neither source are listed but do not fail.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
CATALOG = ROOT / "Amate/Localizable.xcstrings"
INFO_CATALOG = ROOT / "Amate/InfoPlist.xcstrings"
FLOOR = ROOT / "scripts/strings-floor.txt"
UPSTREAM = ROOT / "Generated/qm/QM"

# Instructions to the voice model, not copy shown to people.
NOT_COPY = {"NativeVoiceProtocol.swift"}
# Keys amate's own code shares with upstream on purpose. A key that is only an interpolation, such as
# Text("\(count)"), has no words to translate. ("⟨⟩" is HOLE, defined below.)
SHARED: set[str] = {"⟨⟩"}

CALLS = (
    "Text|Button|Label|Toggle|Section|TextField|SecureField|Picker|Menu|ContentUnavailableView|"
    "LabeledContent|Link|navigationTitle|alert|confirmationDialog|help|accessibilityLabel|"
    "accessibilityHint|Tab|NavigationLink|ProgressView|Stepper|DatePicker|ShareLink"
)
# Arguments of the qm parts that patches/qm-ios/0002 to 0004 make look up their text, and the
# prompt of `searchable`.
ARGS = "title|busyTitle|subtitle|label|status|placeholder|message|prompt|guidance"
# A literal passed straight in, or the first branch of `cond ? "A" : "B"` (the second is read after it).
START = re.compile(
    rf'(?:\b(?:{CALLS})\(\s*(?:[^"()\n]*\?\s*)?|\b(?:{ARGS}|String\(localized|localizedString\(forKey):\s*'
    rf'(?:[^"()\n,]*\?\s*)?|\b(?:status|closingStatus)\s*=\s*(?:[^"()\n,]*\?\s*)?|\bfail\(\s*|QMError\.message\(\s*)"'
)
# These take a String that is looked up whole at run time, so an interpolated literal never matches a key.
# `status =`, `closingStatus =` and `fail(` set the voice screen's status line, which 0003 looks up.
BY_STRING = re.compile(rf'(?:\b(?:{ARGS}):|localizedString\(forKey:|\b(?:status|closingStatus)\s*=|\bfail\(|QMError\.message\()')
ELSE_BRANCH = re.compile(r'\s*:\s*"')
HOLE = "⟨⟩"
PLACEHOLDER = re.compile(r"%(?:\d+\$)?(?:lld|ld|d|@|f|\.\d+f|u|llu)")
LONG_VOWELS = ["サーバー", "ユーザー", "ブラウザー", "フォルダー", "コンピューター", "パラメーター"]


def literal_at(s: str, i: int) -> tuple[str, int] | None:
    """Reads the string literal whose opening quote is at s[i]; interpolations become HOLE."""
    if s.startswith('"""', i):
        return None
    out, j = [], i + 1
    while j < len(s):
        c = s[j]
        if c == "\n":
            return None
        if c == '"':
            return "".join(out), j + 1
        if c == "\\":
            if s[j + 1] == "(":
                depth, j = 1, j + 2
                while depth:
                    if s[j] == '"':
                        inner = literal_at(s, j)
                        if inner is None:
                            return None
                        j = inner[1]
                        continue
                    depth += {"(": 1, ")": -1}.get(s[j], 0)
                    j += 1
                out.append(HOLE)
                continue
            out.append({"n": "\n", "t": "\t", '"': '"', "\\": "\\"}.get(s[j + 1], s[j + 1]))
            j += 2
            continue
        out.append(c)
        j += 1
    return None


def keys_in(paths, start=START, unreachable=None) -> dict[str, str]:
    """Keys the sources look up. Interpolated literals that reach a String lookup go to `unreachable`."""
    found = {}
    for path in paths:
        s = path.read_text()
        for m in start.finditer(s):
            by_string = BY_STRING.match(m.group(0)) is not None
            lit = literal_at(s, m.end() - 1)
            while lit:
                text, end = lit
                if text.strip():
                    if by_string and HOLE in text and unreachable is not None:
                        unreachable.setdefault(text, path.name)
                    else:
                        found.setdefault(text, path.name)
                branch = ELSE_BRANCH.match(s, end)
                lit = literal_at(s, branch.end() - 1) if branch else None
    return found


def norm(key: str) -> str:
    return PLACEHOLDER.sub(HOLE, key.replace("%%", "%"))


def main() -> int:
    if not UPSTREAM.is_dir():
        print("Generated/qm is missing; run scripts/prepare-qm.sh first.", file=sys.stderr)
        return 2
    strings = json.loads(CATALOG.read_text())["strings"]
    by_norm = {norm(k): k for k in strings}
    # amate's own code also passes LocalizedStringResource values, so every literal there counts.
    own = keys_in(
        sorted(f for d in ("Amate", "AmateMac", "AmateDesk") for f in (ROOT / d).glob("*.swift")), re.compile('"'))
    unreachable: dict[str, str] = {}
    upstream = keys_in((p for p in sorted(UPSTREAM.glob("*.swift")) if p.name not in NOT_COPY), START, unreachable)
    errors = []

    def value(key, lang):
        unit = strings.get(key, {}).get("localizations", {}).get(lang, {}).get("stringUnit", {})
        return unit.get("value")

    translated = [k for k in upstream if k in by_norm and value(by_norm[k], "ja")]
    floor = int(FLOOR.read_text().split()[0])
    if len(translated) < floor:
        errors.append(f"{len(translated)} upstream keys have ja, below the floor of {floor}")

    for k, where in sorted(upstream.items()):
        if not re.search(r"\bQM\b", k):
            continue
        key = by_norm.get(k)
        en, ja = (value(key, "en"), value(key, "ja")) if key else (None, None)
        if not en or not ja or "QM" in en or "QM" in ja:
            errors.append(f"QM key needs en and ja values naming AMATE ({where}): {k!r}")

    info = json.loads(INFO_CATALOG.read_text())["strings"]
    for name in sorted(set(re.findall(r"(NS\w+UsageDescription):", (ROOT / "project.yml").read_text()))):
        if not info.get(name, {}).get("localizations", {}).get("ja", {}).get("stringUnit", {}).get("value"):
            errors.append(f"InfoPlist.xcstrings has no ja for {name}")

    for key, entry in [*strings.items(), *info.items()]:
        holes = len(PLACEHOLDER.findall(key)) if key in strings else 0
        for lang, loc in entry.get("localizations", {}).items():
            v = loc.get("stringUnit", {}).get("value", "")
            if len(PLACEHOLDER.findall(v)) != holes:
                errors.append(f"{lang} value has other placeholders than its key: {key!r}")
            if lang != "ja":
                continue
            if re.search(r"[()]", v):
                errors.append(f"ja uses half-width brackets: {key!r}")
            if "—" in v and "—" not in key:
                errors.append(f"ja has a dash the English lacks: {key!r}")
            for word in LONG_VOWELS:
                if word in v:
                    errors.append(f"ja writes {word} (drop the long vowel): {key!r}")

    for k, where in sorted(unreachable.items()):
        if k in by_norm:
            errors.append(f"interpolated text reaches a String lookup and never matches its key ({where}): {k!r}")

    for k in sorted(set(own) & set(upstream) - SHARED):
        errors.append(f"key used by both amate and upstream qm: {k!r}")

    known = {norm(k) for k in own} | {norm(k) for k in upstream}
    stale = sorted(k for k in strings if norm(k) not in known)
    missing = len(upstream) - len(translated)
    print(f"upstream keys: {len(upstream)}, with ja: {len(translated)}, without: {missing}, floor: {floor}")
    if stale:
        print(f"catalog keys found in no source ({len(stale)}):")
        for k in stale:
            print(f"  {k!r}")
    for e in errors:
        print(f"error: {e}", file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
