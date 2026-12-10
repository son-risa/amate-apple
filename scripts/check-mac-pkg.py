#!/usr/bin/env python3
"""Checks that the Mac App Store package carries the provisioning profile behind its App ID.

usage: scripts/check-mac-pkg.py <Amate.pkg>
The data protection keychain (patches/qm-ios/0011) honours com.apple.application-identifier only
when a profile authorizes it; without one every session write fails with -34018. Fails when:
- the package holds no Amate.app, or the app has no Contents/embedded.provisionprofile;
- the profile's application identifier is not RA5A5W7PJB.jp.co.sonrisa.amate;
- the app's signature claims a different application identifier;
- the app claims a restricted entitlement (an App Group, a keychain access group, the team
  identifier, or any com.apple.developer.* key) that the profile does not authorize. taskgated then
  reports "Unsatisfied entitlements" and clears the app's entitlements-validated flag, and the data
  protection keychain stops honouring the application identifier too. The profile authorizes
  `<team>.*` App Groups once the App ID has the App Groups capability;
- the profile gives App Groups or keychain access groups the app claims as something other than a list.

scripts/test_check_mac_pkg.py runs this against stand-ins for pkgutil, codesign and security.
"""
import fnmatch
import pathlib
import plistlib
import subprocess
import sys
import tempfile

APP_ID = "RA5A5W7PJB.jp.co.sonrisa.amate"
KEY = "com.apple.application-identifier"
LISTS = ("com.apple.security.application-groups", "keychain-access-groups")
# Restricted entitlements a profile must authorize, besides com.apple.developer.* keys.
RESTRICTED = (*LISTS, "com.apple.developer.team-identifier")


def restricted(key: str) -> bool:
    return key in RESTRICTED or (key.startswith("com.apple.developer.") and key != KEY)


def unauthorized(key, claimed, granted) -> list[str]:
    """What the app claims under `key` that the profile's value does not cover. Strings in the profile
    may end in `*`, as `<team>.*` does; a single string (com.apple.developer.* keys given as "*") is one
    pattern. App Groups and keychain access groups must be lists in the profile."""
    if key in LISTS and not isinstance(granted, list):
        return [f"the profile's {key} is {granted!r}, not a list"]
    patterns = granted if isinstance(granted, list) else [granted]

    def covered(item) -> bool:
        return isinstance(item, str) and any(isinstance(g, str) and fnmatch.fnmatchcase(item, g) for g in patterns)

    refused = f"which the profile does not authorize ({granted!r})"
    if isinstance(claimed, list):
        return [f"the app claims {key} {item!r}, {refused}" for item in claimed if not covered(item)]
    if isinstance(claimed, str):
        return [] if covered(claimed) else [f"the app claims {key} {claimed!r}, {refused}"]
    if claimed is False or claimed == granted:
        return []
    return [f"the app claims {key} {claimed!r}, {refused}"]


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
            granted_all = info.get("Entitlements", {})
            for key, claimed in sorted(claims.items()):
                if restricted(key):
                    if key not in granted_all:
                        problems.append(f"the app claims {key} {claimed!r}, which the profile does not grant at all")
                    else:
                        problems += [p for p in unauthorized(key, claimed, granted_all[key]) if p not in problems]

    for p in problems:
        print(p, file=sys.stderr)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
