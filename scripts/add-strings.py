#!/usr/bin/env python3
"""Adds translations to a String Catalog and writes it back in the layout the repo keeps.

usage: scripts/add-strings.py <catalog.xcstrings> [<additions.json>]
additions.json maps a key to {"ja": "...", "en": "..."} ("en" only where the shown English differs
from the key). Existing values for the same key and language are replaced. Without additions the
catalog is only rewritten, which shows whether the layout round-trips.
"""
import json
import sys


def q(s: str) -> str:
    return json.dumps(s, ensure_ascii=False)


def unit(lang: str, value: str) -> str:
    return f'        {q(lang)} : {{ "stringUnit" : {{ "state" : "translated", "value" : {q(value)} }} }}'


def write(catalog: dict) -> str:
    out = ["{", f'  "sourceLanguage" : {q(catalog["sourceLanguage"])},', '  "strings" : {']
    keys = sorted(catalog["strings"], key=lambda k: (k.casefold(), k))
    for i, key in enumerate(keys):
        entry = catalog["strings"][key]
        unknown = set(entry) - {"shouldTranslate", "localizations"}
        if unknown:
            raise SystemExit(f"{key!r} has fields this script does not write: {sorted(unknown)}")
        body = []
        if "shouldTranslate" in entry:
            body.append(f'      "shouldTranslate" : {json.dumps(entry["shouldTranslate"])}')
        if "localizations" in entry:
            locs = entry["localizations"]
            lines = []
            for lang in sorted(locs):
                if set(locs[lang]) != {"stringUnit"}:
                    raise SystemExit(f"{key!r} {lang} is not a plain stringUnit")
                lines.append(unit(lang, locs[lang]["stringUnit"]["value"]))
            body.append('      "localizations" : {\n' + ",\n".join(lines) + "\n      }")
        text = f"    {q(key)} : {{\n" + ",\n".join(body) + "\n    }" if body else f"    {q(key)} : {{\n\n    }}"
        out.append(text + ("," if i < len(keys) - 1 else ""))
    out += ["  },", f'  "version" : {q(catalog["version"])}', "}"]
    return "\n".join(out) + "\n"


def main() -> int:
    path = sys.argv[1]
    catalog = json.load(open(path))
    if len(sys.argv) > 2:
        for key, langs in json.load(open(sys.argv[2])).items():
            entry = catalog["strings"].setdefault(key, {})
            for lang, value in langs.items():
                entry.setdefault("localizations", {})[lang] = {
                    "stringUnit": {"state": "translated", "value": value}
                }
    open(path, "w").write(write(catalog))
    return 0


if __name__ == "__main__":
    sys.exit(main())
