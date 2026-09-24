# Project status

Updated: 2026-09-24

## Current phase: 12 — Settings relaunch fix validated in isolation; full Codemagic CI pending

| Gate | Status | Evidence |
| --- | --- | --- |
| CODE COMPLETE | YES — PHASE 12 MACHINE SCOPE | Original icon, graphite launch, consistent Rolls navigation, validated support/privacy links and release identity |
| WINDOWS CHECKS | PASS | Structure/whitespace/XML/JSON, 13 portable tests, YAML/Python syntax and opaque 1024px icon validated; original icon visually reviewed |
| CODEMAGIC MACOS CI | PENDING — FIXED CANDIDATE | [First `ios-ci` run](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab4f123f1f4550f93d7c638) passed unsigned Release build/audit and 56 unit tests, then failed Settings relaunch. [Focused sound regression](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab51518ad0af8544f4463de) passed with the audio-actor fix; full current `ios-ci` has not run |
| UNIT / UI TESTS | PARTIAL — CURRENT CANDIDATE | 56 unit tests and eight primary UI tests passed before the first failure. The new focused sound regression passed on Codemagic. Full current candidate expects 56 unit + 10 primary UI + 4 secondary UI tests. Historical Phase 11: 54 unit + 9 primary UI + 4 secondary UI passed on GitHub macOS |
| SIMULATOR QA | PENDING — PHASE 12 | Review final Settings/Rolls shots and built icon metadata |
| PHYSICAL DEVICE QA | PENDING | No device tests performed |
| BLOCKERS | ENGINEERING WORK ACTIVE | Owner connected the private repository to personal Codemagic. Run full `ios-ci` and unsigned archive; signing, physical QA and public-page approval remain later owner gates |

## Completed setup

- Existing Git 2.53.0.windows.1 and PowerShell 7.6.5 verified.
- Official GitHub CLI 2.101.0 installed using winget; authenticated as `johnsmith185452` using browser flow and Windows keyring.
- Local repository initialized on `main` at `C:\Users\endri\Projects\pocketroll-ios`.
- [Private GitHub repository](https://github.com/johnsmith185452/pocketroll-ios) created and `origin` configured; privacy verified through GitHub CLI.
- No Swift/Xcode/macOS installed on Windows. No signing credentials requested or stored.

## NEXT WORK

First unfinished gate: run manual `ios-ci` on the cleaned fix candidate, then inspect the full Release audit, 56 unit, 10 primary UI and 4 secondary UI results. The first Codemagic run established 56 passing unit tests, eight passing primary UI tests, and a Settings relaunch timeout; Release build/audit passed. Focused repeats reproduced that timeout when sound was enabled. A bare relaunch, relaunch after opening Settings, and a Settings screenshot without preference changes passed quickly. Deferring only `AVAudioPlayer.prepareToPlay()` made the focused test pass in 38 seconds; moving audio work onto a serial actor made it pass in 28 seconds in [build 10](https://codemagic.io/app/6ab4f0fb0aff2a04eed78ef5/build/6ab51518ad0af8544f4463de). The extra diagnostic probes and markers have been removed, leaving the minimal sound regression and original Settings test. GitHub run 35974738301 at `22e0295134bb74f0b362ab6db40daacb20a22fd1` never allocated a runner due to billing; GitHub Actions is no longer the active Apple path. After full `ios-ci` passes, start manual `ios-archive` and inspect the actual iPhoneOS/arm64 archive and installed Xcode export help before signed delivery.

Independent Phases 13–14 preparation includes manual Codemagic unsigned archive, signed export and upload workflows, scripts/release.py with profile/preflight/cleanup checks, an eight-stage Windows owner wizard adapted to Codemagic secret entry, metadata/privacy/support drafts, TestFlight guide and evidence/checklist. No archive, signing or upload has executed. The interactive owner wizard was not run.

The support Site is privately deployed and awaits the owner's answer to a public-access question. Project ID `appgprj_6ab4dc6f667c819186a3313c720c6847`; checkout `C:/Users/endri/OneDrive/Dokumen/ChatGPT/pocketroll/pocketroll-support`; source `894610e8c37153cf1ebd57486f0acc863329030f`; version `appgprj_6ab4dc6f667c819186a3313c720c6847~appgver_7c9e2bf5bf6881918d5a80603d829686`; successful deployment `appgdep_6ab4dff91f208191a7900d6644646f30`. Review URL https://pocketroll-support.zay-kaliwang-1218.chatgpt.site and /privacy.html. Do not register a second site. Windows publishing uses Git Bash on PATH and TAR_OPTIONS=--force-local; do not store short-lived credentials. If public access is approved, change its audience and configure the real URLs in source/GitHub variables, then verify the final app build. Owner publisher/contact: POCKETROLL / endriartono1@gmail.com. Physical quality and purchases remain pending/deferred.

## Passed phase evidence

- Phase 0: [run 35587431914](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35587431914), commit `c05b3c078ebf89502e1b744605a330960f50fd86`: unsigned build and 1 simulator UI test passed; four portable simulator-selector tests passed.
- Phase 1: [run 35589592568](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35589592568), commit `d20bdb8e133a6c250aefb401a0493da69041d638`: unsigned build, 2 UI tests, screenshot export and Codex screenshot review passed. macOS 26.6.2, Xcode 26.6, Swift 6.3.3, XcodeGen 2.46.0.
- Phase 2: [run 35591875477](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35591875477), commit `0826ebedbfbe2484038befdbe9f89d6f1475bcbd`: unsigned build, 9 unit tests and 2 UI tests passed; permission-screen screenshots reviewed. Capture-settings isolation and a startup/interruption race were fixed before this gate passed.
- Phase 3: [run 35593541614](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35593541614), commit `9b9c068fd478c1674d569acceb37a15bb0807f99`: unsigned build, 14 unit tests and 2 UI tests passed; the original WAV is bundled and decodable. Hardware feedback remains pending.
- Phase 4: [run 35597060396](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35597060396), commit `4c4c925cb81cf0da308c1daec2716e0c9b0a4c01`: unsigned build, 14 unit tests and 4 UI tests passed, including three consecutive normal-motion captures. Normal/Reduce Motion final screenshots reviewed; next-photo action visible. An initial missed simulator tap did not recur on an unchanged repeat or the final run; its exact cause is unconfirmed.
- Phase 5: [run 35598590758](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35598590758), commit `4cdacfd6fc2b9735ede52f1f5ce0fb86fd1c7524`: unsigned build, 24 unit tests and 4 UI tests passed. Developing-print screenshot reviewed; hold control and progress visible. Real sensor response and VoiceOver remain pending.

- Phase 6: [run 35600435606](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35600435606), commit `6cda89bcd7cd4d0fcef4cfb2d42d5b86abfa3421`: unsigned build, 29 unit tests and 4 UI tests passed. P400/MILK/MONO screenshots and visible print controls reviewed on 2026-09-24 after recovery from a usage-limited session. Initial typed tone-curve point mismatch fixed before this pass. Reference-photo quality and device profiling remain pending.

- Phase 7: [run 35963780385](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35963780385), commit `572437103a8db581ba8ccb573ffbf8bafb0f7426`: unsigned build, 39 unit tests and 5 UI tests passed. Real temporary SwiftData storage covered reload, stable rolls, failed metadata writes, legacy/orphan originals, trash recovery and thumbnail deletion. Full capture/film/favorite/relaunch/delete/relaunch flow passed. Film v2 and Rolls screenshots reviewed. Fixed explicit empty-state accessibility grouping, scroll-to-visible UI interactions, and random-alpha grain amplification measured by a previously failing flat-field test.

Phase 8 evidence: [run 35965070656](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35965070656), commit `fdc027e88922123eab5a4dda12838413b0b6b649`. Pocket 01 Shelf, camera selection guards, film preservation and resume tests passed. Screenshot reviewed on 2026-09-24: original vector camera, included films and Use action are legible and reachable.

Phase 9 evidence: [run 35967129879](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35967129879), commit `90ae8bbede384672335f5e40e35632862ac5fdd0`. Build, 52 unit tests and 7 UI tests passed. Export tests cover permission refusal, Photos write errors, independent copies, rendering/deletion races, cancellation, stale callbacks and expiry cleanup. Preferences persisted across process relaunch. Preferences and P400 revealed-print screenshots reviewed: Save/Share and Next are visible, copy is legible and privacy content scrolls. Native device integrations remain unverified.

## Manual QA still required

Broader simulator/device layout matrix, VoiceOver review, camera lenses, capture performance, haptics, Core Motion, Photos integration, hardware safe-area behavior, thermal behavior and real-world performance. Signing, TestFlight and App Store operations are not attempted.

Phase 11 evidence: [run 35972950869](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35972950869), commit `f5e401fa15b48abe2488bf78e5676ca6df425a10`. Optimized Release build and real bundle audit passed; 54 unit, 9 primary UI and 4 secondary UI tests passed. Only expected destination/AppIntents notices appeared, with no Swift source warnings. Prior same-source UI screenshots at b88f42d were reviewed at 1170×2532 and 1320×2868; the final correction only tightened device-family configuration. XcodeGen target-level presets required an explicit iPhone override on each target.
