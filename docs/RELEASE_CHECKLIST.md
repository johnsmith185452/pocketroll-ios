# Release checklist

Release readiness: **FAIL — not ready for distribution.** Version 1.0.0 passed current-source Codemagic build/unit/UI and unsigned iPhoneOS archive verification. Signing, TestFlight and physical acceptance remain unverified. A prepared file is not an executed release gate.

| Check | Status | Evidence / action |
| --- | --- | --- |
| Included camera/films and scope | PASS | Pocket 01 + P400/MILK/MONO implemented. No purchases, subscriptions, unused product IDs or paywalls; D018 |
| Core Debug/Release builds | PASS | Phase 11 run 35972950869, source f5e401f, built/audited Release and passed 54 unit + 9 primary UI + 4 secondary UI tests |
| Current candidate Apple build/tests | PASS | [Codemagic `ios-ci`](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab5184f682cf30c3534f825) at `f644879`: optimized Release/audit, 56 unit + 10 primary UI + 4 secondary UI tests |
| Bundle ID registered | MANUAL ACTION REQUIRED | Owner registers exact com.endriartono.pocketroll and creates matching App Store Connect record |
| Version and upload build number | MANUAL ACTION REQUIRED | 1.0.0 configured; owner chooses an unused 1–9999 build for each accepted upload |
| Signing certificate/profile/team | MANUAL ACTION REQUIRED | Run owner wizard and enter secrets in Codemagic `ios_delivery`; actual signing has not executed |
| Entitlements and capabilities | MANUAL ACTION REQUIRED | No app capability file requested; source and Phase 11 background-mode audit clear. Verify actual signed identity/entitlements after signing |
| Camera permission/capture | MANUAL ACTION REQUIRED | Purpose string and state/permission tests pass; real authorization, lens, focus, flash/zoom and lifecycle QA pending |
| Photos add-only permission/export | MANUAL ACTION REQUIRED | Purpose string and export/error tests pass; physical Photos authorization/save verification pending |
| Native sharing | MANUAL ACTION REQUIRED | Share/Copy/return passed on both simulators. Physical recipients and copies need testing |
| Privacy manifest and required-reason APIs | PASS | Phase 11 actual bundle: no collection/tracking, FileTimestamp C617.1 and UserDefaults CA92.1. Re-audit final candidate; see RELEASE_EVIDENCE.md |
| Privacy/support policy and public links | MANUAL ACTION REQUIRED | Owner supplied POCKETROLL and endriartono1@gmail.com. Copy prepared; public page approval/availability and final support practices remain to confirm |
| In-app privacy/support links | MANUAL ACTION REQUIRED | Validated configuration path and Apple build passed; final public URLs and link navigation on a device remain pending |
| Encryption declaration | MANUAL ACTION REQUIRED | Source declares exempt/OS-only scope via ITSAppUsesNonExemptEncryption=false; owner reviews final Apple answers |
| Original icons and launch | MANUAL ACTION REQUIRED | Original opaque 1024px icon/generator/SVG and graphite launch are ready. Compiled icon/launch metadata passed Release audit; physical visual review pending |
| Release debug fixture exclusion | PASS | Current Codemagic actual Release binary excluded simulator fixture identifiers |
| Release logging / third-party SDKs | PASS | Source audit: fixed operational/state logs, no captured content or secrets, no external runtime SDKs |
| Known bugs | MANUAL ACTION REQUIRED | T002/R002/T003 resolved by passing simulator gates. Hardware Q001 and signing R001 remain |
| Dynamic Type / Reduce Motion | MANUAL ACTION REQUIRED | Automated flows and screenshots passed two simulators; final physical accessibility review pending |
| VoiceOver / iOS 18 runtime | MANUAL ACTION REQUIRED | No physical VoiceOver or minimum-OS runtime evidence |
| Performance, memory, heat and low storage | MANUAL ACTION REQUIRED | Measurement plan prepared; no physical measurements. Do not mark from simulator timing |
| Unsigned iPhoneOS archive | PASS | [Codemagic `ios-archive`](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab52469386684b4d08bd60b) at `e5322df`: build number 14, iPhoneOS/arm64 Release archive, bundle audit and installed Xcode export-option check passed |
| Signed archive/export | MANUAL ACTION REQUIRED | Requires successful unsigned gate and owner signing setup; not attempted |
| TestFlight upload/processing/install | MANUAL ACTION REQUIRED | Codemagic `ios-testflight` prepared; no upload, Apple processing or physical install attempted |
| Store name/subtitle/description/keywords | MANUAL ACTION REQUIRED | APP_STORE_METADATA.md drafted; owner checks availability and approves final store copy |
| Legal seller/copyright/review contact | MANUAL ACTION REQUIRED | Owner provides actual account identity, rights-holder and review phone/name; public brand alone is insufficient |
| Store screenshots/content rights | MANUAL ACTION REQUIRED | Engineering fixtures are not a final marketing set. Capture representative final UI/photos with required dimensions and rights |
| Age rating/accessibility labels | MANUAL ACTION REQUIRED | Complete current Apple questionnaires; claim only verified capabilities |
| Price/territories/business declarations | MANUAL ACTION REQUIRED | Free initial scope; owner chooses distribution and required account declarations |
| Submission and release | MANUAL ACTION REQUIRED | Owner authorizes final App Store submission/release after every technical and device gate |

See [release evidence](RELEASE_EVIDENCE.md), [TestFlight guide](TESTFLIGHT_GUIDE.md), [manual tests](MANUAL_DEVICE_TESTS.md) and [performance acceptance](PERFORMANCE_ACCEPTANCE.md). No billing change, membership purchase, signing, upload or submission has been performed by the agent.
