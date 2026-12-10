#!/usr/bin/env python3
"""Runs scripts/check-mac-pkg.py against stand-ins for pkgutil, codesign and security.

usage: python3 -m unittest discover -s scripts -p 'test_*.py'
The stand-ins are put first on PATH: pkgutil lays out an Amate.app holding the profile, codesign
prints the entitlements the app claims, and security prints the profile as it is (a plain plist).
"""
import os
import pathlib
import plistlib
import subprocess
import sys
import tempfile
import unittest

SCRIPT = pathlib.Path(__file__).resolve().parent / "check-mac-pkg.py"
APP_ID = "RA5A5W7PJB.jp.co.sonrisa.amate"
GROUPS = "com.apple.security.application-groups"
KEYCHAIN = "keychain-access-groups"
TEAM = "com.apple.developer.team-identifier"

FAKES = {
    # pkgutil --expand-full <pkg> <out>
    "pkgutil": """#!/bin/sh
app="$3/Payload/Amate.app/Contents"
mkdir -p "$app"
touch "$app/Info.plist"
if [ -n "$FAKE_PROFILE" ]; then cp "$FAKE_PROFILE" "$app/embedded.provisionprofile"; fi
""",
    # codesign -d --entitlements - --xml <app>
    "codesign": '#!/bin/sh\ncat "$FAKE_CLAIMS"\n',
    # security cms -D -i <profile>
    "security": '#!/bin/sh\ncat "$4"\n',
}


def claims(**extra):
    return {"com.apple.application-identifier": APP_ID, TEAM: "RA5A5W7PJB", GROUPS: ["RA5A5W7PJB.jp.co.sonrisa.amate"], **extra}


def profile(**extra):
    entitlements = {
        "com.apple.application-identifier": APP_ID,
        TEAM: "RA5A5W7PJB",
        GROUPS: ["RA5A5W7PJB.*"],
        KEYCHAIN: ["RA5A5W7PJB.*"],
        **extra,
    }
    return {"Name": "Amate Mac App Store", "ExpirationDate": "2027-12-01", "Entitlements": entitlements}


class CheckMacPkgTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = pathlib.Path(self.tmp.name)
        bin_dir = self.dir / "bin"
        bin_dir.mkdir()
        for name, body in FAKES.items():
            path = bin_dir / name
            path.write_text(body)
            path.chmod(0o755)
        self.env = {**os.environ, "PATH": f"{bin_dir}:{os.environ['PATH']}"}

    def tearDown(self):
        self.tmp.cleanup()

    def run_check(self, app_claims, app_profile):
        claims_path = self.dir / "claims.plist"
        claims_path.write_bytes(plistlib.dumps(app_claims))
        env = {**self.env, "FAKE_CLAIMS": str(claims_path), "FAKE_PROFILE": ""}
        if app_profile is not None:
            profile_path = self.dir / "profile.plist"
            profile_path.write_bytes(plistlib.dumps(app_profile))
            env["FAKE_PROFILE"] = str(profile_path)
        return subprocess.run(
            [sys.executable, str(SCRIPT), str(self.dir / "Amate.pkg")], env=env, capture_output=True, text=True
        )

    def assertFails(self, result, words):
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertIn(words, result.stderr)

    def test_a_package_the_profile_covers_passes(self):
        result = self.run_check(claims(**{KEYCHAIN: [APP_ID]}), profile())
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_a_missing_profile_fails(self):
        self.assertFails(self.run_check(claims(), None), "embedded.provisionprofile is missing")

    def test_another_application_identifier_fails(self):
        self.assertFails(
            self.run_check(claims(**{"com.apple.application-identifier": "OTHER.jp.co.sonrisa.amate"}), profile()),
            "the app's signature claims",
        )

    def test_an_app_group_outside_the_profile_fails(self):
        self.assertFails(self.run_check(claims(**{GROUPS: ["OTHERTEAM.group"]}), profile()), "OTHERTEAM.group")

    def test_a_keychain_group_outside_the_profile_fails(self):
        self.assertFails(self.run_check(claims(**{KEYCHAIN: ["OTHERTEAM.jp.co.sonrisa.amate"]}), profile()), KEYCHAIN)

    def test_another_team_identifier_fails(self):
        self.assertFails(self.run_check(claims(**{TEAM: "OTHERTEAM"}), profile()), TEAM)

    def test_a_developer_entitlement_the_profile_lacks_fails(self):
        key = "com.apple.developer.associated-domains"
        self.assertFails(self.run_check(claims(**{key: ["applinks:example.com"]}), profile()), key)

    def test_app_groups_in_the_profile_that_are_not_a_list_fail(self):
        # A string would be read one character at a time, and "*" would match every group.
        self.assertFails(self.run_check(claims(), profile(**{GROUPS: "RA5A5W7PJB.*"})), "not a list")

    def test_a_developer_entitlement_the_profile_gives_as_a_wildcard_passes(self):
        key = "com.apple.developer.associated-domains"
        result = self.run_check(claims(**{key: ["applinks:example.com"]}), profile(**{key: "*"}))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_a_developer_entitlement_outside_a_string_in_the_profile_fails(self):
        key = "com.apple.developer.associated-domains"
        self.assertFails(
            self.run_check(claims(**{key: ["applinks:example.com"]}), profile(**{key: "applinks:other.example"})),
            "applinks:example.com",
        )

    def test_groups_the_app_does_not_claim_are_not_checked(self):
        result = self.run_check(claims(), profile(**{KEYCHAIN: "RA5A5W7PJB.*"}))
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_unrestricted_entitlements_need_no_profile_entry(self):
        result = self.run_check(claims(**{"com.apple.security.network.client": True}), profile())
        self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
