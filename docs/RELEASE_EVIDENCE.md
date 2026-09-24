# Release evidence and limits

Candidate: 1.0.0. Public publisher POCKETROLL, support endriartono1@gmail.com. No signed/uploaded build exists yet.

| Evidence | Result |
| --- | --- |
| Phase 11 source `f5e401fa15b48abe2488bf78e5676ca6df425a10` | [CI 35972950869](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35972950869): Debug and optimized Release builds, actual-bundle audit, 54 unit + 9 UI + 4 second-iPhone UI tests PASS |
| Toolchain | macOS 26.6.2; Xcode 26.6; Swift 6.3.3; XcodeGen 2.46.0 |
| Simulator scope | iPhone 17e and iPhone 17 Pro Max, iOS 26.5; automated launch, large text and native sharing on both |
| Screenshot review | Normal/Reduce Motion, developing print, all films, Rolls, Shelf, Preferences, native share and largest text reviewed during phases 4–11. Largest-text resolutions 1170×2532 and 1320×2868 |
| Phase 12 source `22e0295134bb74f0b362ab6db40daacb20a22fd1` | Windows checks PASS. [CI 35974738301](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35974738301) NOT EXECUTED: GitHub billing/spending restriction, no runner steps. New icon/launch/links are not Apple-verified |
| Archive / signed export / upload | PENDING. Workflow prepared; macOS account block prevents execution |
| Real iPhone / iOS 18 / performance | PENDING. No measurements or physical integration results |

## Source audit

The app uses Apple SDKs with no external runtime package, network photo service, advertising, analytics, account system, StoreKit product or background mode. Photos is add-only; no Photos read permission or location permission exists. Privacy manifest declares FileTimestamp C617.1 for app-container files and UserDefaults CA92.1 for preferences, with no tracking or collected data types. OSLog statements contain fixed operational notices or the public camera-state label; no image bytes, file paths, identifiers, tokens or user photos are logged.

Originals are immutable and separate from derivatives. Storage faults and export rendering races are covered by actual temporary SwiftData/filesystem tests. These tests cannot prove low-space behavior, device-lock protection, backup/restore or performance on a physical iPhone.

The simulator camera fixture is guarded by both DEBUG and targetEnvironment(simulator). Phase 11's real Release binary scan found none of its identifiers. Phase 12 extends this audit to the actual compiled icon, launch metadata and version; that new audit has not run on macOS yet.

No app entitlements file or extra capability is requested. The signed workflow will validate the actual signed app identifier and absence of a debug entitlement after credentials exist. Actual provisioning/signature validation is still PENDING.

## Recoverable verification sequence

1. Owner resolves GitHub Actions billing/spending and confirms jobs may run.
2. Dispatch iOS CI at the latest main and inspect every step; expected 56 unit + 9 primary UI + 4 secondary UI, plus Release audit. Review Phase 12 screenshots.
3. Dispatch unsigned Release preparation at that source; inspect actual iPhoneOS/arm64 archive, bundle audit, build number and installed Xcode export help.
4. Review/fix the prepared signing path against that help; complete the owner wizard, public pages, signed export and intentional upload.
5. Record processed TestFlight build and physical QA; then complete store submission.

Do not replace PENDING with PASS from source inspection or portable tests. GitHub artifacts expire after seven days; retain useful screenshots/log evidence privately before relying on it for a later release review. Exact source SHAs and run links remain in project status.
