# Codemagic build and delivery

POCKETROLL is authored on Windows, stored in the private GitHub repository, built on Codemagic's personal macOS M2 runner, and validated on a physical iPhone through TestFlight. `project.yml` remains the Xcode project source; `codemagic.yaml` is the active Apple build configuration. GitHub Actions macOS files remain manual historical references and do not run on push.

## Connect once

Sign in to [Codemagic](https://codemagic.io) with a **personal** account. Add application → GitHub → authorize access to the private `johnsmith185452/pocketroll-ios` repository → select it. Keep the repository private. Select YAML configuration when Codemagic detects `codemagic.yaml`. Do not enable an automatic webhook yet. The [Codemagic app connection guide](https://docs.codemagic.io/getting-started/adding-apps/) and [YAML guide](https://docs.codemagic.io/yaml-basic-configuration/yaml-getting-started/) describe the current screens.

In that app, select **Start new build**, branch **main**, workflow **ios-ci**. This deliberately starts one unsigned run. It needs no Apple Developer membership or secrets. The M2 instance is eligible for Codemagic's [personal free minutes](https://docs.codemagic.io/billing/pricing/); every workflow has an empty event list, so ordinary commits do not spend minutes. Run on a relevant candidate commit or after a fix. Check the build's commit SHA against the repository, then inspect the Release bundle audit, unit/UI test steps, selected simulator IDs, logs, `.xcresult` results and screenshots. Record the build URL, counts and actual result in `PROJECT_STATUS.md`.

The `ios-ci` workflow installs XcodeGen if needed, generates the project, lists schemes, selects two available iPhone simulators dynamically, builds an unsigned optimized Release app, audits its real bundle, runs all shared-scheme tests on the first phone, then repeats launch and export interaction UI tests on a second phone. Failure propagates through `set -euo pipefail`. Collected artifacts are logs, simulator catalog, test results and screenshots; built app products are not exported. `xcode: latest` selects Codemagic's current stable Xcode, and the toolchain log records its exact version. If a later upgrade causes a regression, pin a currently supported version and record why.

## Archive and TestFlight

After `ios-ci` passes at the current source, manually start **ios-archive** on `main`. It produces and audits an unsigned iPhoneOS/arm64 archive without credentials. Its archived app cannot be installed on an iPhone. Inspect archive logs before setting up signing.

The signed workflows are separately manual: **ios-export** signs an App Store IPA without uploading, and **ios-testflight** signs and uploads to App Store Connect. Neither submits for App Store review or releases the app. Each uses the existing `scripts/release.py` preflight/profile/signature validation and a temporary keychain. Codemagic's `PROJECT_BUILD_NUMBER` becomes the build number across all workflows; check that it is unused for version 1.0.0 before upload. A successful upload still needs Apple processing and a physical TestFlight install.

In the Codemagic application's **Settings → Environment variables**, create group `ios_delivery`. Add these values as **Secret**; the signed workflows import the group. The normal `ios-ci` and `ios-archive` workflows never import it. The Windows owner wizard `bash scripts/apple-setup.sh` walks through Apple account setup and puts each value on the clipboard for direct entry in Codemagic; it never prints the values or writes them into Git.

| Secret name | Obtain from |
| --- | --- |
| `APPLE_TEAM_ID` | Apple Developer membership details |
| `IOS_CERTIFICATE_BASE64` | Base64 of the encrypted Apple Distribution `.p12` created by the owner wizard |
| `IOS_CERTIFICATE_PASSWORD` | Password chosen for that `.p12` |
| `IOS_PROFILE_BASE64` | Base64 of the matching App Store Connect `.mobileprovision` |
| `ASC_KEY_ID` | App Store Connect Team API key ID |
| `ASC_ISSUER_ID` | App Store Connect Team API issuer ID |
| `ASC_PRIVATE_KEY` | The downloaded Team API `.p8` contents; required only by upload mode |
| `POCKETROLL_PRIVACY_POLICY_URL` | Final public HTTPS privacy page |
| `POCKETROLL_SUPPORT_URL` | Final public HTTPS support page |

Use an App Store Connect Team API key with sufficient App Manager permission. The owner must handle Apple Developer enrollment, App ID/app record, agreements and account authentication. Do not paste private values into chat. The support Site is currently private, so its URLs are not yet valid for signed delivery. See [Windows-to-TestFlight](TESTFLIGHT_GUIDE.md) and [release checklist](RELEASE_CHECKLIST.md).

Codemagic documentation checked 2026-09-24: [YAML workflows and manual triggers](https://docs.codemagic.io/yaml-basic-configuration/yaml-getting-started/), [personal pricing](https://docs.codemagic.io/billing/pricing/), [environment groups](https://docs.codemagic.io/yaml-basic-configuration/configuring-environment-variables/), [native iOS tests](https://docs.codemagic.io/yaml-testing/testing/), [built-in build numbers](https://docs.codemagic.io/yaml-basic-configuration/environment-variables/), [App Store Connect publishing](https://docs.codemagic.io/yaml-publishing/app-store-connect/).
