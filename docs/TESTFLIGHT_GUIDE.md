# Windows → TestFlight

Current state: the free app is implemented and Phase 11 passed Apple builds/tests. Phase 12's new assets/links are **unverified on Apple platforms** because GitHub blocked runner allocation for billing/spending. The archive/export/upload workflow below is prepared, not yet proven. Resolve that CI gate before distributing a build.

## 1. Restore GitHub macOS jobs

Sign in as `johnsmith185452`, open GitHub Settings → Billing & plans, and inspect Actions usage, payment status and spending limits. Run 35974738301 was rejected before any build step with: “recent account payments have failed or your spending limit needs to be increased.” GitHub does not identify which of those conditions applies in this message. The owner must choose any payment or budget changes. Keep the repository private.

After resolving it, run **iOS CI** on the current `main`. Wait for a green Release audit, 56 unit tests, nine primary UI tests and four second-iPhone UI tests. Then run **iOS Release preparation** with mode **unsigned**. This proves a real iPhoneOS/arm64 archive without signing. An unsigned archive cannot be installed on your iPhone.

## 2. Complete Apple setup once

You need an Apple Developer membership with the required account permissions. Complete Apple's own authentication, payment, agreements and identity steps yourself. No Mac is required for the scripted path: Git for Windows supplies OpenSSL for the certificate request, and GitHub's macOS runner performs Xcode signing.

Open **Git Bash** from the Windows Start menu, then run:

```bash
cd "$HOME/Projects/pocketroll-ios"
bash scripts/apple-setup.sh
```

The eight-stage wizard opens the relevant Apple pages and guides membership/team ID, explicit App ID/app record, encrypted private key/CSR, Apple Distribution certificate, App Store Connect profile, private GitHub Secrets, Team API key, and public privacy/support URLs. It reuses existing signing files and stops on mismatches or failed GitHub writes. The wizard's shell syntax and data flow were checked; the interactive Apple account journey has not been executed.

The bundle ID must be `com.endriartono.pocketroll`. If Apple rejects it, stop and ask the coding agent to update the source, tests, audit, signing validation and app record consistently. Do not pick a different identifier silently. App name availability also remains unverified.

The wizard creates encrypted signing material under `~/.pocketroll-signing`, outside Git. Keep a secure backup and passwords in your password manager. Never paste a password, `.p12`, `.p8`, private key or profile into chat. Public setup values are remembered in ignored `.env.apple-setup`; it does not contain secrets. P12 uses an encrypted format compatible with macOS's keychain importer. The downloaded certificate must match the CSR's private key.

| GitHub setting | Kind | Source |
| --- | --- | --- |
| APPLE_TEAM_ID | Variable | Apple Developer membership details |
| IOS_CERTIFICATE_BASE64 | Secret | Encrypted P12, Base64 encoded |
| IOS_CERTIFICATE_PASSWORD | Secret | P12 export password |
| IOS_PROFILE_BASE64 | Secret | App Store Connect distribution profile, Base64 encoded |
| ASC_KEY_ID | Variable | App Store Connect Team API key identifier |
| ASC_ISSUER_ID | Variable | Team API issuer ID |
| ASC_PRIVATE_KEY | Secret | Downloaded Team API `.p8` contents |
| POCKETROLL_PRIVACY_POLICY_URL | Variable | Published, public HTTPS policy page |
| POCKETROLL_SUPPORT_URL | Variable | Published, public HTTPS support page |

The Team API key is needed for upload; a signed export needs only signing material and the public URLs. Apple's Developer role supports build upload; provisioning profile creation requires Account Holder/Admin access. Do not revoke unrelated certificates or keys.

## 3. Review a signed export

Open the private repository → Actions → **iOS Release preparation** → Run workflow. Choose `main`, mode **export**, and an unused build number from 1–9999 for version 1.0.0. Leaving it blank uses this workflow's run number. Re-running a previously accepted upload needs a new number.

The workflow checks the team, profile identity, expiry, distribution type, allowed capabilities and certificate pairing; creates a temporary runner keychain; archives Release; audits the actual bundle; verifies the signature; then exports an App Store IPA. Signing keys stay in the runner's temporary area and are cleaned up on normal success/failure. GitHub disposes the hosted VM after the job, including abrupt cancellation. Private artifacts expire after seven days.

Mode **export does not upload**. An App Store IPA is not a file you can directly install on your iPhone. Inspect the job result and retained logs. A green unsigned job does not prove the signed branch works; fix any real signing failure from its log before upload.

## 4. Upload intentionally

After the signed export passes, choose mode **upload** in the same manual workflow. This signs and uploads through `xcodebuild -exportArchive` using the Team API key. It does not submit the app for App Store review, message testers, or release it publicly. A successful command only confirms that command's result; App Store Connect must still process and accept the build.

Open App Store Connect → POCKETROLL → TestFlight. Wait for processing. Address Apple's validation/export-compliance messages. Add yourself to an internal testing group with access to the processed build. Install Apple's TestFlight app on your iPhone, sign in with the invited Apple account, and install POCKETROLL there. Apple controls the exact account prompts and availability.

TestFlight builds expire after 90 days. External testers can require Beta App Review. Start with your own internal test, then follow Apple's current rules before broader testing. No tester invitations are sent by this repository's automation.

## 5. Test the actual app

Complete [manual device tests](MANUAL_DEVICE_TESTS.md) and [performance acceptance](PERFORMANCE_ACCEPTANCE.md). Record iPhone model, iOS version, app version/build, result and reproduction details. Priority: permissions, real capture/orientation/flash/focus/zoom, rapid capture/backgrounding, original preservation, low storage, haptics/silent mode, motion, Photos save, share recipients, VoiceOver, largest text, Reduce Motion, thermal behavior and public links.

Use the oldest supported iOS 18 device/runtime you can obtain and a current iPhone. Current CI proves iOS 26.5 simulator behavior, not iOS 18 runtime compatibility. Never describe unmeasured capture latency, memory or heat as passing.

## 6. App Store submission

Only after device acceptance, complete [metadata](APP_STORE_METADATA.md), [privacy](PRIVACY_POLICY.md), [support](SUPPORT.md), final screenshots and every item in the [release checklist](RELEASE_CHECKLIST.md). The owner provides legal seller/copyright details, review contact and phone, territory/price/age-rating declarations and final submission/release authorization.

Sources checked 2026-09-24: [Apple profile creation](https://developer.apple.com/help/account/provisioning-profiles/create-an-app-store-provisioning-profile), [API access](https://developer.apple.com/help/app-store-connect/get-started/app-store-connect-api), [upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds), [TestFlight overview](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview), [GitHub signing setup](https://docs.github.com/en/actions/how-tos/deploy/deploy-to-third-party-platforms/sign-xcode-applications).
