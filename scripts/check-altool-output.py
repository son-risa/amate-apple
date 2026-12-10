#!/usr/bin/env python3
"""Passes only when altool's JSON output says the upload was taken.

usage: scripts/check-altool-output.py <altool.json>
Some versions of altool report App Store Connect's refusal (ITMS-…) and still exit 0, so the exit code
alone is not enough. Apple does not document the JSON's keys. An upload that was taken looked like
this in the workflow's run of 2026-12-10 (altool 26.40.1):
  {"details": {"delivery-uuid": "…", "transferred": "…"}, "os-version": "…",
   "success-message": "No errors uploading archive at '…/Amate.pkg'.", "tool-path": "…", "tool-version": "…"}
So this passes only when the top-level success-message holds "No errors uploading". Any top-level key
whose name holds "error" (product-errors, tool-error, errors, …) fails when it is not empty, even
beside a success.

scripts/test_check_altool_output.py runs this against outputs of each shape.
"""
import json
import sys

SUCCESS = "No errors uploading"


def problems(text: str) -> list[str]:
    start = text.find("{")
    if start < 0:
        return ["altool wrote no JSON, so whether the upload was taken is not known"]
    try:
        output = json.loads(text[start:])
    except json.JSONDecodeError as error:
        return [f"altool's JSON could not be read ({error})"]
    if not isinstance(output, dict):
        return [f"altool's JSON is {type(output).__name__}, not an object"]
    found = []
    errors = output.get("product-errors")
    if errors is not None and not isinstance(errors, list):
        found.append(f"product-errors is {errors!r}, not a list")
    for key, value in output.items():
        if "error" in key.lower() and value not in (None, "", [], {}):
            items = value if isinstance(value, list) else [value]
            found += [f"{key}: {json.dumps(item, ensure_ascii=False)}" for item in items]
    message = output.get("success-message")
    if not found and not (isinstance(message, str) and SUCCESS in message):
        found.append(f"altool's success-message does not say {SUCCESS!r}, so the upload is not known to have been taken")
    return found


def main() -> int:
    with open(sys.argv[1], encoding="utf-8") as f:
        found = problems(f.read())
    for problem in found:
        print(problem, file=sys.stderr)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
