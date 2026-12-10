# Release

Builds go to testers through TestFlight. The app is not on the App Store.

## Steps

1. Merge the change into `main` after CI passes.
2. In the Actions tab, run the **TestFlight** workflow on `main` for iOS, and **TestFlight (Mac)** for the Mac app.
3. To retry a failed run, start a new run. Do not re-run the old one.

The workflow does not run the tests. It archives, exports and uploads the Release build.

## How the workflow signs and uploads

The TestFlight workflow (`.github/workflows/testflight.yml`, run by hand) archives the app and uploads it to App Store Connect. It signs with an App Store Connect API key kept as secrets `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8` of the `testflight` environment, which admits runs from `main` only, and numbers each build with the workflow's run number. Automatic signing makes a new Apple Development certificate named "Created via API" on every clean runner, and the account refuses new certificates after about ten, so the last step (`scripts/revoke-ci-certificates.py`) revokes the development certificates with that name; certificates made on people's Macs and Apple's cloud-managed distribution certificate are left alone. The app icon is the placeholder set `AmateIcon` in `Amate/Assets.xcassets`; qm's asset catalog has its own `AppIcon`, which is not used.

- The API key needs the Admin role: exporting signs with a cloud-managed distribution certificate.
- The app record for `jp.co.sonrisa.amate` must exist in App Store Connect.
- The workflow runs only on main. To retry a failed run, start a new one instead of re-running it: a re-run keeps the run number, and App Store Connect refuses a build number it already has.
- Each run makes a new Apple Development certificate for the archive, since the runner starts empty. If they pile up under Certificates (made via API), keep one in the environment as a PKCS #12 secret and import it before archiving.

## The Mac app

`.github/workflows/testflight-mac.yml` (TestFlight (Mac), run by hand) archives the scheme `AmateMac` and uploads it with the same key and environment. For a Mac app, the export makes an installer package signed for the Mac App Store. Unlike iOS, it writes the package to disk (the shared `ExportOptions.plist` with `destination` set to `export`), runs `scripts/check-mac-pkg.py` on it, and uploads that same package with `xcrun altool`. Because some versions of altool exit 0 on a refusal, `scripts/check-altool-output.py` then fails the run unless the `success-message` of altool's JSON says the upload was taken and no field named for errors holds anything. The check stops the run before the upload when `Amate.app/Contents/embedded.provisionprofile` is missing or its application identifier, or the one the app's signature claims, is not `RA5A5W7PJB.jp.co.sonrisa.amate`, or when the app claims an App Group the profile does not authorize. In either case the data protection keychain refuses the session (-34018): an App Group outside the profile makes macOS clear the app's entitlements-validated flag. The profile authorizes `RA5A5W7PJB.*` only when the App ID `jp.co.sonrisa.amate` has the App Groups capability. The app TestFlight installs has no such file, so the package is the last place it can be seen. It shares the concurrency group `testflight` with the iOS workflow, so the two never run at once: each revokes the CI development certificates when it ends. The group keeps only one run waiting: a run started while another waits replaces the waiting one, which is then cancelled, so start the second only after the first has begun or ended.

- Its builds are numbered 100000 plus its own run number. The iOS workflow numbers its builds with its run number from 1, and the two platforms share one app record, so the Mac numbers stay clear of them.
- Automatic signing makes a Mac development profile for the archive, which may need at least one Mac registered under Devices in the developer account. If the first archive fails for lack of devices, register a Mac there and start a new run.
- The Mac app has the iOS app's bundle identifier (universal purchase), so App Store Connect needs macOS added to the existing app record (Add Platform) before the first upload.
- The upload needs a category (`LSApplicationCategoryType`) and an icon with the Mac sizes; CI's Release build checks both are in the bundle.
- A TestFlight build keeps the session in the data protection keychain. If signing in on such a build says it could not save the session, the signature lacks the application identifier.
- Developer ID signing is not used for this app.

## AMATE Desk

`.github/workflows/desk-release.yml` (AMATE Desk release, run by hand on `main`) builds AMATE Desk signed with Developer ID, has Apple notarize it, staples the ticket, and puts a zip of the app on a draft GitHub Release named `amate-desk-<version>-<run number>`. Publish the draft by hand after trying the build. People unzip it and move `AmateDesk.app` to the Applications folder; there is no automatic update yet.

- It runs in the `testflight` environment (main only) and uses its secrets: `DEVELOPER_ID_P12` (the Developer ID Application certificate with its private key, exported as PKCS #12 and base64-encoded), `DEVELOPER_ID_P12_PASSWORD` (the password given when it was exported), and the App Store Connect API key the TestFlight workflows use (`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`) to notarize.
- The certificate goes into a keychain made for the run with a random password and deleted at the end. Only the Account Holder can make a Developer ID certificate, so it cannot be made on CI as the development certificates are; when it expires, export the new one into the same secrets.
- Signing is manual, so no certificates are made or revoked. The workflow shares the concurrency group `testflight` so it never runs beside the TestFlight workflows; the same rule about waiting runs applies.
- Before notarizing, `scripts/check-desk-app.py` checks the signed app's entitlements, hardened runtime and Info.plist. After stapling, the workflow checks the signature, the ticket and Gatekeeper's assessment.
- The version is `MARKETING_VERSION` of `AmateDesk` in `project.yml`; the build number is the workflow's run number.
- Replacing the app with a newer build signed the same way keeps the permissions people have given it.
