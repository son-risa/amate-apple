#!/usr/bin/env python3
"""Runs scripts/xcresult-tap.py against a stand-in for xcrun.

usage: python3 -m unittest discover -s scripts -p 'test_*.py'
The stand-in is put first on PATH and prints the bundle's tests.json or summary.json. Their shape is that of real bundles
of Xcode 27.2 (2026-12-30): a passing run, a run with a failed, a crashed, a skipped and an expected failure, and a failed build.
"""
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest

SCRIPT = pathlib.Path(__file__).resolve().parent / "xcresult-tap.py"
XCRUN = """#!/bin/sh
# xcrun xcresulttool get test-results <what> --path <bundle> --format json
[ "$1 $2 $3 $5 $7 $8" = "xcresulttool get test-results --path --format json" ] || { echo "unexpected: $*" >&2; exit 64; }
cat "$6/$4.json"
"""


def bundle_node(name, results, kind="Unit test bundle"):
    """results: {"Class/method": result}"""
    suites = {}
    for test, result in results.items():
        suite, method = test.split("/")
        suites.setdefault(suite, []).append(
            {"name": f"{method}()", "nodeIdentifier": f"{test}()", "nodeType": "Test Case", "result": result,
             "children": [{"name": "failed - no", "nodeType": "Failure Message"}] if result == "Failed" else []})
    return {"name": name, "nodeType": kind,
            "children": [{"name": s, "nodeType": "Test Suite", "children": c} for s, c in suites.items()]}


class XcresultTapTests(unittest.TestCase):
    def run_script(self, results, status, total=None, kind="Unit test bundle", files=None):
        with tempfile.TemporaryDirectory() as tmp:
            root = pathlib.Path(tmp)
            (root / "bin").mkdir()
            (root / "bin/xcrun").write_text(XCRUN)
            (root / "bin/xcrun").chmod(0o755)
            nodes = [{"name": "Amate", "nodeType": "Test Plan", "children": [bundle_node("AmateTests", results, kind)]}]
            written = {"tests": json.dumps({"testNodes": nodes if results else []}),
                       "summary": json.dumps({"totalTestCount": len(results) if total is None else total})}
            for name, text in {**written, **(files or {})}.items():
                if text is not None:
                    (root / f"{name}.json").write_text(text)
            env = {**os.environ, "PATH": f"{root / 'bin'}:{os.environ['PATH']}"}
            return subprocess.run([sys.executable, str(SCRIPT), str(root), str(status)],
                                  capture_output=True, text=True, env=env)

    def assert_stops(self, run, why):
        self.assertEqual((run.returncode, run.stdout), (1, ""), run.stderr)
        self.assertIn(why, run.stderr)

    def test_every_test_is_named_as_in_the_ledger(self):
        run = self.run_script({"ATests/testOne": "Passed", "BTests/testTwo": "Passed"}, 0)
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertEqual(run.stdout.splitlines(), ["ok 1 - AmateTests/ATests/testOne", "ok 2 - AmateTests/BTests/testTwo",
                                                   "# tests 2", "# fail 0"])

    def test_ui_tests_are_named_too(self):
        run = self.run_script({"ATests/testOne": "Passed"}, 0, kind="UI test bundle")
        self.assertIn("ok 1 - AmateTests/ATests/testOne", run.stdout)

    def test_failed_skipped_and_expected_failures(self):
        run = self.run_script({"ATests/testA": "Failed", "ATests/testB": "Skipped", "ATests/testC": "Expected Failure"}, 65)
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertEqual(run.stdout.splitlines(), ["not ok 1 - AmateTests/ATests/testA", "ok 2 - AmateTests/ATests/testB # SKIP",
                                                   "ok 3 - AmateTests/ATests/testC", "# tests 3", "# fail 1"])

    def test_a_failed_build_stops(self):
        self.assert_stops(self.run_script({}, 65), "holds no test")

    def test_a_list_shorter_than_the_summary_stops(self):
        self.assert_stops(self.run_script({"ATests/testA": "Passed"}, 0, total=2), "the summary counts 2")

    def test_an_exit_code_that_no_failed_test_explains_stops(self):
        self.assert_stops(self.run_script({"ATests/testA": "Passed"}, 65), "0 tests failed")
        self.assert_stops(self.run_script({"ATests/testA": "Failed"}, 0), "1 tests failed")

    def test_an_unknown_result_stops(self):
        self.assert_stops(self.run_script({"ATests/testA": "unknown"}, 0), "ATests/testA=unknown")

    def test_a_bundle_that_cannot_be_read_stops(self):
        one = {"ATests/testA": "Passed"}
        self.assert_stops(self.run_script(one, 0, files={"tests": None}), "xcresulttool tests exited")
        self.assert_stops(self.run_script(one, 0, files={"summary": "not json"}), "did not print JSON")


if __name__ == "__main__":
    unittest.main()
