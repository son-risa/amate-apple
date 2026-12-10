#!/usr/bin/env python3
"""Runs scripts/check-altool-output.py against altool outputs of each shape.

usage: python3 -m unittest discover -s scripts -p 'test_*.py'
"""
import json
import pathlib
import subprocess
import sys
import tempfile
import unittest

SCRIPT = pathlib.Path(__file__).resolve().parent / "check-altool-output.py"
TAKEN = {"success-message": "No errors uploading archive at '/tmp/export/Amate.pkg'."}


class CheckAltoolOutputTests(unittest.TestCase):
    def run_check(self, text):
        with tempfile.NamedTemporaryFile("w", suffix=".json") as f:
            f.write(text)
            f.flush()
            return subprocess.run([sys.executable, str(SCRIPT), f.name], capture_output=True, text=True)

    def assertFails(self, text, words):
        result = self.run_check(text)
        self.assertEqual(result.returncode, 1, result.stderr)
        self.assertIn(words, result.stderr)

    def test_an_upload_that_was_taken_passes(self):
        result = self.run_check("Running altool at path '/x/altool'...\n" + json.dumps(TAKEN))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_the_success_may_sit_deeper_in_the_output(self):
        result = self.run_check(json.dumps({"details": [{"message": TAKEN["success-message"]}]}))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_no_json_fails(self):
        self.assertFails("UPLOAD FAILED", "no JSON")

    def test_json_that_cannot_be_read_fails(self):
        self.assertFails("{not json", "could not be read")

    def test_an_empty_object_fails(self):
        self.assertFails("{}", "not known to have been taken")

    def test_null_product_errors_without_a_success_fail(self):
        self.assertFails('{"product-errors": null}', "not known to have been taken")

    def test_product_errors_that_are_not_a_list_fail(self):
        self.assertFails(json.dumps({**TAKEN, "product-errors": "ITMS-90000"}), "not a list")

    def test_a_tool_error_fails(self):
        self.assertFails('{"tool-error": "x"}', "tool-error")

    def test_product_errors_fail_even_beside_a_success(self):
        output = {**TAKEN, "product-errors": [{"code": 409, "message": "ITMS-90189: Redundant Binary Upload"}]}
        self.assertFails(json.dumps(output), "ITMS-90189")


if __name__ == "__main__":
    unittest.main()
