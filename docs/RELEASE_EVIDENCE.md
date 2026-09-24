# Release evidence and limits

Candidate: 1.0.0. Public publisher POCKETROLL, support endriartono1@gmail.com. No signed/uploaded build exists yet.

| Evidence | Result |
| --- | --- |
| Phase 11 source `f5e401fa15b48abe2488bf78e5676ca6df425a10` | [CI 35972950869](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35972950869): Debug and optimized Release builds, actual-bundle audit, 54 unit + 9 UI + 4 second-iPhone UI tests PASS |
| Toolchain | macOS 26.6.2; Xcode 26.6; Swift 6.3.3; XcodeGen 2.46.0 |
| Simulator scope | iPhone 17e and iPhone 17 Pro Max, iOS 26.5; automated launch, large text and native sharing on both |
| Screenshot review | Normal/Reduce Motion, developing print, all films, Rolls, Shelf, Preferences, native share and largest text reviewed during phases 4–11. Largest-text resolutions 1170×2532 and 1320×2868 |
| Phase 12 source `f644879c45c938177dbe2fac655f371c442621dd` | [Codemagic CI](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab5184f682cf30c3534f825) PASS on M2/Xcode 26.6/iOS 26.5: optimized Release and actual-bundle audit, 56 unit + 10 primary UI + 4 second-iPhone UI tests. Includes original Settings relaunch and sound regression |
| Archive / signed export / upload | [Unsigned iPhoneOS archive](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab52469386684b4d08bd60b) PASS at `e5322df`: build number 14, actual Release bundle audit and arm64 executable. Installed Xcode 26.6 lists all export options used by the script. Signed export/upload PENDING |
| Real iPhone / iOS 18 / performance | PENDING. No measurements or physical integration results |

## Source audit

The app uses Apple SDKs with no external runtime package, network photo service, advertising, analytics, account system, StoreKit product or background mode. Photos is add-only; no Photos read permission or location permission exists. Privacy manifest declares FileTimestamp C617.1 for app-container files and UserDefaults CA92.1 for preferences, with no tracking or collected data types. OSLog statements contain fixed operational notices or the public camera-state label; no image bytes, file paths, identifiers, tokens or user photos are logged.

Originals are immutable and separate from derivatives. Storage faults and export rendering races are covered by actual temporary SwiftData/filesystem tests. These tests cannot prove low-space behavior, device-lock protection, backup/restore or performance on a physical iPhone.

The simulator camera fixture is guarded by both DEBUG and targetEnvironment(simulator). Phase 12's real optimized Release audit passed for fixture exclusion, compiled icon, launch metadata and version. This does not replace visual review of final screenshots or a physical-device inspection.

No app entitlements file or extra capability is requested. The signed workflow will validate the actual signed app identifier and absence of a debug entitlement after credentials exist. Actual provisioning/signature validation is still PENDING.

## Recoverable verification sequence

1. Review Phase 12 screenshot artifacts from the passed `ios-ci` run.
2. Review final Phase 12 screenshot artifacts before signed delivery.
3. Review/fix the prepared signing path against installed Xcode; complete the owner wizard, public pages, `ios-export` and intentional `ios-testflight`.
4. Record processed TestFlight build and physical QA; then complete store submission.

Do not replace PENDING with PASS from source inspection or portable tests. Retain useful screenshots/log evidence privately before relying on it for a later release review. Exact source SHAs and run links remain in project status.
