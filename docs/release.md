# Release

Builds go to testers through TestFlight. The app is not on the App Store.

## Steps

1. Merge the change into `main` after CI passes.
2. In the Actions tab, run the **TestFlight** workflow on `main`.
3. To retry a failed run, start a new run. Do not re-run the old one.

The workflow does not run the tests. It archives, exports and uploads the Release build.

## How the workflow signs and uploads

The TestFlight workflow (`.github/workflows/testflight.yml`, run by hand) archives the app and uploads it to App Store Connect. It signs with an App Store Connect API key kept as secrets `ASC_KEY_ID`, `ASC_ISSUER_ID` and `ASC_KEY_P8` of the `testflight` environment, which admits runs from `main` only, and numbers each build with the workflow's run number. Automatic signing makes a new Apple Development certificate named "Created via API" on every clean runner, and the account refuses new certificates after about ten, so the last step (`scripts/revoke-ci-certificates.py`) revokes the development certificates with that name; certificates made on people's Macs and Apple's cloud-managed distribution certificate are left alone. The app icon is the placeholder set `AmateIcon` in `Amate/Assets.xcassets`; qm's asset catalog has its own `AppIcon`, which is not used.

- The API key needs the Admin role: exporting signs with a cloud-managed distribution certificate.
- The app record for `jp.co.sonrisa.amate` must exist in App Store Connect.
- The workflow runs only on main. To retry a failed run, start a new one instead of re-running it: a re-run keeps the run number, and App Store Connect refuses a build number it already has.
- Each run makes a new Apple Development certificate for the archive, since the runner starts empty. If they pile up under Certificates (made via API), keep one in the environment as a PKCS #12 secret and import it before archiving.
