#!/usr/bin/env python3
"""Check what the app declares to the operating system (NF-2 and NF-8).

NF-2: iPhone with iOS 18 or later and Mac with macOS 15 or later; iPad is not a target.
NF-8: microphone and camera use, APNs, background audio and voip, the qm and qm-desktop
URL schemes, no encryption beyond the system's, a privacy manifest that names UserDefaults
(reason CA92.1) and no tracking; on Mac, a menu bar app without a Dock icon, the Services
item Ask AMATE, and the App Sandbox with outgoing network access only.

project.yml is read as text (no YAML library on the runner); each check names the line it
expects, so a change that drops or alters a declaration turns this red.

Usage: python3 scripts/check-os-declarations.py [repo root]
"""
import plistlib
import re
import sys
from pathlib import Path


def target_block(text: str, name: str) -> str:
    """The lines of one target under `targets:` (two-space indent), up to the next target."""
    m = re.search(rf"^  {re.escape(name)}:\n(.*?)(?=^  \S|\Z)", text, re.M | re.S)
    return m.group(1) if m else ""


def main() -> int:
    root = Path(sys.argv[1] if len(sys.argv) > 1 else ".")
    project = (root / "project.yml").read_text(encoding="utf-8")
    errors: list[str] = []

    def need(where: str, text: str, pattern: str, what: str) -> None:
        if not re.search(pattern, text, re.M):
            errors.append(f"{where}: {what} (expected /{pattern}/)")

    def forbid(where: str, text: str, pattern: str, what: str) -> None:
        if re.search(pattern, text, re.M):
            errors.append(f"{where}: {what} (found /{pattern}/)")

    # NF-2
    need("project.yml", project, r'^\s+iOS: "18\.0"$', "NF-2: iOS deployment target 18.0")
    need("project.yml", project, r'^\s+macOS: "15\.0"$', "NF-2: macOS deployment target 15.0")
    ios = target_block(project, "Amate")
    mac = target_block(project, "AmateMac")
    if not ios:
        errors.append("project.yml: target Amate not found")
    if not mac:
        errors.append("project.yml: target AmateMac not found")
    need("Amate", ios, r'^\s+TARGETED_DEVICE_FAMILY: "1"$', "NF-2: iPhone only (no iPad)")

    # NF-8, iPhone app
    need("Amate", ios, r"^\s+INFOPLIST_KEY_NSMicrophoneUsageDescription: \S", "NF-8: microphone use")
    need("Amate", ios, r"^\s+NSCameraUsageDescription: \S", "NF-8: camera use")
    need("Amate", ios, r"^\s+aps-environment: \S", "NF-8: APNs notifications")
    need("Amate", ios, r"^\s+UIBackgroundModes: \[audio, voip\]$", "NF-8: background audio and voip")
    need("Amate", ios, r"^\s+CFBundleURLSchemes: \[qm, qm-desktop\]$", "NF-8: qm and qm-desktop URL schemes")
    need("Amate", ios, r"^\s+INFOPLIST_KEY_ITSAppUsesNonExemptEncryption: NO$", "NF-8: no non-exempt encryption")

    # NF-8, Mac app
    need("AmateMac", mac, r"^\s+INFOPLIST_KEY_LSUIElement: YES$", "NF-8: menu bar app without a Dock icon")
    need("AmateMac", mac, r"^\s+INFOPLIST_KEY_ITSAppUsesNonExemptEncryption: NO$", "NF-8: no non-exempt encryption")
    need("AmateMac", mac, r"^\s+default: Ask AMATE$", "NF-8: Services item Ask AMATE")
    need("AmateMac", mac, r"^\s+com\.apple\.security\.app-sandbox: true$", "NF-8: App Sandbox")
    need("AmateMac", mac, r"^\s+com\.apple\.security\.network\.client: true$", "NF-8: outgoing network access")
    forbid("AmateMac", mac, r"^\s+com\.apple\.security\.network\.server: true$", "NF-8: no incoming network access")

    # NF-8, privacy manifest
    manifest_path = root / "upstream/qm-ios/QM/PrivacyInfo.xcprivacy"
    manifest = plistlib.loads(manifest_path.read_bytes())
    apis = {
        a.get("NSPrivacyAccessedAPIType"): a.get("NSPrivacyAccessedAPITypeReasons")
        for a in manifest.get("NSPrivacyAccessedAPITypes", [])
    }
    if apis != {"NSPrivacyAccessedAPICategoryUserDefaults": ["CA92.1"]}:
        errors.append(f"{manifest_path.name}: NF-8: only UserDefaults with reason CA92.1, got {apis}")
    if manifest.get("NSPrivacyTracking", False):
        errors.append(f"{manifest_path.name}: NF-8: NSPrivacyTracking must be absent or false")
    if manifest.get("NSPrivacyTrackingDomains"):
        errors.append(f"{manifest_path.name}: NF-8: no tracking domains")

    for e in errors:
        print(f"::error::{e}")
    if errors:
        return 1
    print("OS declarations match NF-2 and NF-8")
    return 0


if __name__ == "__main__":
    sys.exit(main())
