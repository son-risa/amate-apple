#!/usr/bin/env python3
"""Checks that the Mac App Store package carries the provisioning profile behind its App ID.

usage: scripts/check-mac-pkg.py <Amate.pkg>
The data protection keychain (patches/qm-ios/0011) honours com.apple.application-identifier only
when a profile authorizes it; without one every session write fails with -34018. Fails when:
- the package holds no Amate.app, or the app has no Contents/embedded.provisionprofile;
- the profile's application identifier is not RA5A5W7PJB.jp.co.sonrisa.amate;
- the app's signature claims a different application identifier;
- the app claims an App Group the profile does not authorize. taskgated then reports "Unsatisfied
  entitlements" and clears the app's entitlements-validated flag, and the data protection keychain
  stops honouring the application identifier too. The profile authorizes `<team>.*` once the App ID
  has the App Groups capability.
"""
import fnmatch
import pathlib
import plistlib
import subprocess
import sys
import tempfile

APP_ID = "RA5A5W7PJB.jp.co.sonrisa.amate"
KEY = "com.apple.application-identifier"
GROUPS = "com.apple.security.application-groups"


def main() -> int:
    pkg = pathlib.Path(sys.argv[1])
    with tempfile.TemporaryDirectory() as tmp:
        out = pathlib.Path(tmp) / "expanded"
        subprocess.run(["pkgutil", "--expand-full", str(pkg), str(out)], check=True)
        apps = [p for p in out.rglob("Amate.app") if (p / "Contents/Info.plist").is_file()]
        if len(apps) != 1:
            print(f"{pkg.name}: expected one Amate.app, found {[str(a.relative_to(out)) for a in apps]}", file=sys.stderr)
            return 1
        app = apps[0]
        problems = []

        signed = subprocess.run(
            ["codesign", "-d", "--entitlements", "-", "--xml", str(app)], check=True, capture_output=True
        ).stdout
        claims = plistlib.loads(signed) if signed.strip() else {}
        if claims.get(KEY) != APP_ID:
            problems.append(f"the app's signature claims {KEY} {claims.get(KEY)!r}, not {APP_ID!r}")

        profile = app / "Contents/embedded.provisionprofile"
        if not profile.is_file():
            problems.append(f"{profile.relative_to(out)} is missing")
        else:
            decoded = subprocess.run(
                ["security", "cms", "-D", "-i", str(profile)], check=True, capture_output=True
            ).stdout
            info = plistlib.loads(decoded)
            granted = info.get("Entitlements", {}).get(KEY)
            if granted != APP_ID:
                problems.append(f"the profile {info.get('Name')!r} grants {KEY} {granted!r}, not {APP_ID!r}")
            else:
                print(f"profile {info.get('Name')!r} grants {KEY} {granted}, expires {info.get('ExpirationDate')}")
            allowed = info.get("Entitlements", {}).get(GROUPS, [])
            for group in claims.get(GROUPS, []):
                if not any(fnmatch.fnmatchcase(group, pattern) for pattern in allowed):
                    problems.append(f"the app claims the App Group {group!r}, which the profile does not authorize ({allowed!r})")

    for p in problems:
        print(p, file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
