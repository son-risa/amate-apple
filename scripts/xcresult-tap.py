#!/usr/bin/env python3
"""Prints the tests of one xcodebuild run as tap, read from the result bundle Xcode writes.

usage: scripts/xcresult-tap.py <result.xcresult> <xcodebuild's exit code>
The .vicara/*-tap.sh runners use it. xcodebuild's own output is not read for names: the app under test writes to the same
stream, and a line it cuts into loses that test's name without a word (the likely cause of run 52576873377 listing 82 of 83 tests twice).
When the bundle cannot be read, or does not agree with itself or with the exit code, it says why on stderr, prints no tap
and exits 1, so the mutation runner stops on it instead of taking a short list for the whole one.
"""
import json
import subprocess
import sys

# XCTest reports a test whose failure was expected (XCTExpectFailure) as passed.
WORD = {"Passed": "ok", "Expected Failure": "ok", "Skipped": "ok", "Failed": "not ok"}


class Unreadable(Exception):
    pass


def read(bundle: str, what: str) -> dict:
    run = subprocess.run(["xcrun", "xcresulttool", "get", "test-results", what, "--path", bundle, "--format", "json"],
                         capture_output=True, text=True)
    if run.returncode != 0:
        raise Unreadable(f"xcresulttool {what} exited {run.returncode}: {run.stderr.strip()[-300:]}")
    try:
        return json.loads(run.stdout)
    except ValueError as e:
        raise Unreadable(f"xcresulttool {what} did not print JSON: {e}")


def cases(nodes: list, bundle: str = "") -> list:
    """(name, result) of every test, named <test bundle>/<class>/<method> as in .vicara/ledger/tests.json."""
    found = []
    for node in nodes:
        kind = node.get("nodeType", "")
        if kind == "Test Case":
            found.append((f"{bundle}/{node['nodeIdentifier'].removesuffix('()')}", node.get("result")))
        else:
            found += cases(node.get("children", []), node["name"] if kind.endswith("test bundle") else bundle)
    return found


def tap(bundle: str, status: int) -> list:
    found = cases(read(bundle, "tests").get("testNodes", []))
    if not found:
        raise Unreadable("the bundle holds no test: the build failed, or the tests never started")
    unknown = [f"{name}={result}" for name, result in found if result not in WORD]
    if unknown:
        raise Unreadable(f"results it does not know: {', '.join(unknown[:5])}")
    total = read(bundle, "summary").get("totalTestCount")
    if total != len(found):
        raise Unreadable(f"{len(found)} tests listed, but the summary counts {total}")
    failed = sum(result == "Failed" for _, result in found)
    if (status != 0) != (failed > 0):
        raise Unreadable(f"xcodebuild exited {status}, but {failed} tests failed")
    lines = [f"{WORD[result]} {n} - {name}{' # SKIP' if result == 'Skipped' else ''}"
             for n, (name, result) in enumerate(found, 1)]
    return lines + [f"# tests {len(found)}", f"# fail {failed}"]


def main() -> int:
    try:
        lines = tap(sys.argv[1], int(sys.argv[2]))
    except (Unreadable, KeyError) as e:
        print(f"xcresult-tap: cannot tell which tests ran: {e!r}", file=sys.stderr)
        return 1
    print("\n".join(lines))
    return 0


if __name__ == "__main__":
    sys.exit(main())
