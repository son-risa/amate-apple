#!/usr/bin/env python3
"""Fails when fewer tests ran than a floor file allows, so a test target that stops building or
running its tests does not pass as green.

usage: scripts/check-test-count.py <result.xcresult> <floor file>
The floor file's first word is the number. Raise it when you add tests.
"""
import json
import pathlib
import subprocess
import sys


def main() -> int:
    result, floor_file = sys.argv[1], pathlib.Path(sys.argv[2])
    summary = json.loads(subprocess.run(
        ["xcrun", "xcresulttool", "get", "test-results", "summary", "--path", result, "--format", "json"],
        check=True, capture_output=True, text=True).stdout)
    if "totalTestCount" not in summary:
        print(f"no totalTestCount in the summary; keys: {sorted(summary)}", file=sys.stderr)
        return 1
    ran = summary["totalTestCount"] - summary.get("skippedTests", 0)
    floor = int(floor_file.read_text().split()[0])
    print(f"tests run: {ran} (total {summary['totalTestCount']}, skipped {summary.get('skippedTests', 0)}), floor: {floor}")
    if ran < floor:
        print(f"error: fewer tests ran than {floor_file.name} allows", file=sys.stderr)
        return 1
    if ran > floor:
        print(f"more tests ran than the floor; write {ran} into {floor_file.name}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
