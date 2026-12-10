#!/usr/bin/env python3
"""Passes only when altool's JSON output says the upload was taken.

usage: scripts/check-altool-output.py <altool.json>
Some versions of altool report App Store Connect's refusal (ITMS-…) and still exit 0, so the exit code
alone is not enough. Apple does not document the JSON's keys. The success this looks for is the
sentence altool prints for an upload that was taken ("No errors uploading …", seen in this
workflow's runs before it asked for JSON); anything else fails, including output with no errors and
no success either. Any product-errors or tool-error fails even beside a success.

scripts/test_check_altool_output.py runs this against outputs of each shape.
"""
import json
import sys

SUCCESS = "No errors uploading"


def strings(value):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for item in value.values():
            yield from strings(item)
    elif isinstance(value, list):
        for item in value:
            yield from strings(item)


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
    elif errors:
        found += [json.dumps(error, ensure_ascii=False) for error in errors]
    if "tool-error" in output:
        found.append(f"tool-error: {json.dumps(output['tool-error'], ensure_ascii=False)}")
    if not found and not any(SUCCESS in s for s in strings(output)):
        found.append(f"altool's JSON does not say {SUCCESS!r}, so the upload is not known to have been taken")
    return found


def main() -> int:
    with open(sys.argv[1], encoding="utf-8") as f:
        found = problems(f.read())
    for problem in found:
        print(problem, file=sys.stderr)
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
