# Windows → Codemagic → TestFlight

Current state: Phase 12's optimized Release build, bundle audit, 56 unit tests, 10 primary UI tests and 4 secondary UI tests passed on Codemagic. An unsigned iPhoneOS/arm64 archive also passed. No signed build, upload or physical install is claimed.

## 1. Verify the current candidate

The private GitHub repository is connected to the personal Codemagic account. [Full `ios-ci`](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab5184f682cf30c3534f825) passed at `f644879`; the [latest `ios-archive`](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab52469386684b4d08bd60b) passed at `e5322df`, which changed release-script checks and documentation but no app source. The unsigned archive cannot be installed on your iPhone. Future app-code changes require a fresh `ios-ci` run.

## 2. Complete Apple setup once

The owner needs Apple Developer Program membership and the relevant account permissions. Complete Apple's authentication, payment, identity and legal agreements personally. No Mac is needed for the scripted path: Git for Windows supplies OpenSSL for the certificate request, and Codemagic's macOS runner performs Xcode signing.

Open **Git Bash** from Windows and run:

```bash
cd "$HOME/Projects/pocketroll-ios"
bash scripts/apple-setup.sh
```

The eight-stage wizard guides membership/team ID, explicit App ID and app record, encrypted private key/CSR, Apple Distribution certificate, App Store Connect profile, Codemagic encrypted variables, Team API key, and public privacy/support URLs. It transfers each secret through the local clipboard into Codemagic's `ios_delivery` group and clears the clipboard after confirmation. Its shell syntax and data flow are checked; the interactive Apple journey has not executed. Never paste a password, `.p12`, `.p8`, private key or profile into chat.

The bundle ID must be `com.endriartono.pocketroll`. If Apple rejects it, ask the coding agent to update source, tests, audit, signing validation and app record consistently. Do not silently select another identifier. App name availability remains unverified.

The wizard creates encrypted signing material under `~/.pocketroll-signing`, outside Git. Keep a secure backup and passwords in a password manager. The certificate must match the CSR key. Public setup values are saved to ignored `.env.apple-setup`; private values are not. [Codemagic's secret table](CODEMAGIC.md#archive-and-testflight) identifies every variable and its source. The Team API key needs App Manager access for Codemagic publishing. Do not revoke unrelated Apple credentials.

## 3. Review a signed export

When `ios-ci` and `ios-archive` pass, public support/privacy pages are available, and `ios_delivery` is complete, manually start **ios-export** on current `main` in Codemagic. It validates the team/profile/expiry/certificate, creates a temporary keychain, archives Release, audits the real bundle, verifies the signature and exports an App Store IPA. It does **not** upload. A signed App Store IPA is not directly installable on an iPhone. Inspect the build result and logs; fix actual signing errors before the upload workflow.

Codemagic uses its project-wide build number for each archive/export/upload. Confirm the number is unused for version 1.0.0 before an accepted upload. If the app already has a higher number in App Store Connect, adjust the versioning plan with the coding agent before upload.

## 4. Upload intentionally

After signed export passes, manually start **ios-testflight**. It signs and uploads through `xcodebuild -exportArchive` with the Team API key. It does not submit for App Store review, invite testers or release publicly. A green export/upload command is not the same as Apple's processed and accepted build.

Open App Store Connect → POCKETROLL → TestFlight. Wait for processing, address Apple's validation/export-compliance prompts, and add yourself to an internal testing group with access to the processed build. Install Apple's TestFlight app on your iPhone, sign in with the invited Apple account, and install POCKETROLL. Apple controls the account prompts and availability. External testing can require Beta App Review; start with an internal build.

## 5. Test the actual app

Complete [manual device tests](MANUAL_DEVICE_TESTS.md) and [performance acceptance](PERFORMANCE_ACCEPTANCE.md). Record iPhone model, iOS version, app version/build, result and reproduction details. Prioritize real permission flows, capture/orientation/flash/focus/zoom, rapid capture/backgrounding, immutable originals, low storage, haptics, motion, Photos save, sharing, VoiceOver, large text, Reduce Motion, thermal behavior and public links. Current simulator history used iOS 26.5, not an iOS 18 runtime; do not claim minimum-OS device compatibility without testing.

## 6. App Store submission

After device acceptance, complete [metadata](APP_STORE_METADATA.md), [privacy](PRIVACY_POLICY.md), [support](SUPPORT.md), final screenshots and every item in the [release checklist](RELEASE_CHECKLIST.md). The owner provides legal seller/copyright details, review contact and phone, territory/price/age-rating declarations and final submission/release authorization.

Sources checked 2026-09-24: [Codemagic App Store Connect publishing](https://docs.codemagic.io/yaml-publishing/app-store-connect/), [Apple profile creation](https://developer.apple.com/help/account/provisioning-profiles/create-an-app-store-provisioning-profile), [Apple API access](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api), [Apple upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds), [TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview).
