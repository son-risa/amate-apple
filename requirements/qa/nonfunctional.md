# Non-functional requirements

## NF-1 (list)
- Page: https://docs.amate.ai/apple/requirements/#nf-NF-1
- Text: Languages: the screens and messages of the app on iPhone and Mac are in English and Japanese, chosen from the device's language preferences. Requests to AMATE ask for the same language, so AMATE's messages match.
- Promises: none

## NF-2 (level)
- Page: https://docs.amate.ai/apple/requirements/#nf-NF-2
- Text: Runs on iPhone with iOS 18 or later and on Mac with macOS 15 or later. iPad is not a target.
- Promises: none

## NF-3 (assurance)
- Page: https://docs.amate.ai/apple/requirements/#nf-NF-3
- Text: The string catalogs are checked on every change: the number of upstream strings with a Japanese translation may not fall below a recorded floor, a string that says QM must say AMATE in English and Japanese, Japanese follows the app's style, placeholders match, and every permission sentence has Japanese.
- Promises: none

## NF-4 (assurance)
- Page: https://docs.amate.ai/apple/requirements/#nf-NF-4
- Text: Every change runs a UI tour of the main screens in Japanese and counts the English left on each screen. A screen that shows more English than its recorded ceiling, or that does not open, fails the check.
- Promises: none

## NF-5 (assurance)
- Page: https://docs.amate.ai/apple/requirements/#nf-NF-5
- Text: The upstream copy of qm's iOS client is changed only by the update script, which replaces it with an upstream tree, and the app's changes to it live only in the patches. The build applies the patches with no fuzz, so a patch that no longer applies stops the build.
- Promises: none

## NF-6 (assurance)
- Page: https://docs.amate.ai/apple/requirements/#nf-NF-6
- Text: Build inputs are pinned: Swift packages to the versions in Package.resolved (CI builds only those), GitHub Actions by commit SHA, and the website tools by hash. Changes go in through pull requests that pass CI.
- Promises: none

## NF-7 (assurance)
- Page: https://docs.amate.ai/apple/requirements/#nf-NF-7
- Text: The requirement lists are checked on every change: the list of requests to AMATE and the code locations are rebuilt from the Swift code and must match, and every id the lists name must exist.
- Promises: none

## NF-8 (list)
- Page: https://docs.amate.ai/apple/requirements/#nf-NF-8
- Text: What the app declares to the operating system: microphone and camera use (RD-84), notifications through APNs, background audio and voip (RD-85), the qm and qm-desktop URL schemes (RD-75), no encryption beyond what the system provides, and a privacy manifest that names UserDefaults for the app's own settings (reason CA92.1) and no tracking. On Mac: the app runs from the menu bar without a Dock icon, offers the Services item Ask AMATE for selected text, and runs in the App Sandbox with outgoing network access.
- Promises: none
