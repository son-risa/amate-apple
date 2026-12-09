#!/usr/bin/env python3
"""Checks what a built AmateDesk.app may do, from its signature and Info.plist.

usage: scripts/check-desk-app.py <AmateDesk.app>
Fails when:
- the app's entitlements are anything but the App Group (no sandbox, no microphone or other exception);
- the app or desk inside it lacks the hardened runtime, which keeps the microphone and camera closed
  without their entitlements;
- desk is missing, or the Info.plist asks for the microphone, camera or Apple events;
- the launchd agent's property list is missing or starts something other than the app as the agent.
desk itself can also listen to the microphone (upstream/qm-desk); these checks keep that closed.
"""
import pathlib
import plistlib
import subprocess
import sys

ALLOWED_ENTITLEMENTS = {"com.apple.security.application-groups"}
USAGE_KEYS = {
    "NSMicrophoneUsageDescription",
    "NSCameraUsageDescription",
    "NSAppleEventsUsageDescription",
    "NSSpeechRecognitionUsageDescription",
}


def entitlements(path: pathlib.Path) -> dict:
    out = subprocess.run(
        ["codesign", "-d", "--entitlements", "-", "--xml", str(path)], check=True, capture_output=True
    ).stdout
    return plistlib.loads(out) if out.strip() else {}


def has_runtime(path: pathlib.Path) -> bool:
    info = subprocess.run(["codesign", "-dv", str(path)], check=True, capture_output=True, text=True).stderr
    return any(line.startswith("CodeDirectory") and "runtime" in line for line in info.splitlines())


def main() -> int:
    app = pathlib.Path(sys.argv[1])
    desk = app / "Contents/MacOS/desk"
    problems = []

    extra = set(entitlements(app)) - ALLOWED_ENTITLEMENTS
    if extra:
        problems.append(f"the app has entitlements other than the App Group: {sorted(extra)}")
    if not desk.is_file():
        problems.append(f"{desk} is missing")
    else:
        extra = set(entitlements(desk))
        if extra:
            problems.append(f"desk has entitlements: {sorted(extra)}")
        if not has_runtime(desk):
            problems.append("desk is not signed with the hardened runtime")
    if not has_runtime(app):
        problems.append("the app is not signed with the hardened runtime")

    info = plistlib.loads((app / "Contents/Info.plist").read_bytes())
    asked = USAGE_KEYS & set(info)
    if asked:
        problems.append(f"the Info.plist asks for {sorted(asked)}")

    agent = app / "Contents/Library/LaunchAgents/jp.co.sonrisa.amate.desk.plist"
    if not agent.is_file():
        problems.append(f"{agent} is missing")
    else:
        job = plistlib.loads(agent.read_bytes())
        if job.get("BundleProgram") != "Contents/MacOS/AmateDesk" or job.get("ProgramArguments") != ["AmateDesk", "--agent"]:
            problems.append(f"the agent starts {job.get('BundleProgram')} {job.get('ProgramArguments')}")

    for p in problems:
        print(p, file=sys.stderr)
    if not problems:
        print(f"{app.name}: entitlements, hardened runtime, Info.plist and agent are as expected")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
