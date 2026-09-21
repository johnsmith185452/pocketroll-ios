# Project status

Updated: 2026-09-21

## Current phase: 2 — Camera architecture

| Gate | Status | Evidence |
| --- | --- | --- |
| CODE COMPLETE | YES — PHASE 2 SCOPE | AVFoundation actor, preview/rotation bridge, permission UI, capture, focus, zoom, flash, lifecycle, immutable original storage and unit tests reviewed |
| WINDOWS CHECKS | PASS | Repository checks, YAML/source/target wiring and camera permission text passed static checks; no TODO/force-unwrap/cast workarounds found |
| MACOS CI | PASS | [Run 35591875477](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35591875477), commit `0826ebedbfbe2484038befdbe9f89d6f1475bcbd`: build, 9 unit tests and 2 UI tests passed |
| SIMULATOR QA | PASS — LIMITED MATRIX | Permission notice reviewed at normal and largest text sizes on iPhone 17e; controls reachable, no automatic permission prompt. Hardware capture not exercised |
| PHYSICAL DEVICE QA | PENDING | No device tests performed |
| BLOCKERS | NONE | Private-repository macOS CI executed successfully |

## Completed setup

- Existing Git 2.53.0.windows.1 and PowerShell 7.6.5 verified.
- Official GitHub CLI 2.101.0 installed using winget; authenticated as `johnsmith185452` using browser flow and Windows keyring.
- Local repository initialized on `main` at `C:\Users\endri\Projects\pocketroll-ios`.
- [Private GitHub repository](https://github.com/johnsmith185452/pocketroll-ios) created and `origin` configured; privacy verified through GitHub CLI.
- No Swift/Xcode/macOS installed on Windows. No signing credentials requested or stored.

## Next work

Phase 2 machine gates passed. Proceed to Phase 3: mechanical feedback, explicit transition validation, Core Haptics and original sound infrastructure. Real capture, lens/zoom/focus/flash/orientation, interruption recovery and performance remain physical-iPhone QA requirements.

## Passed phase evidence

- Phase 0: [run 35587431914](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35587431914), commit `c05b3c078ebf89502e1b744605a330960f50fd86`: unsigned build and 1 simulator UI test passed; four portable simulator-selector tests passed.
- Phase 1: [run 35589592568](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35589592568), commit `d20bdb8e133a6c250aefb401a0493da69041d638`: unsigned build, 2 UI tests, screenshot export and Codex screenshot review passed. macOS 26.6.2, Xcode 26.6, Swift 6.3.3, XcodeGen 2.46.0.
- Phase 2: [run 35591875477](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35591875477), commit `0826ebedbfbe2484038befdbe9f89d6f1475bcbd`: unsigned build, 9 unit tests and 2 UI tests passed; permission-screen screenshots reviewed. Capture-settings isolation and a startup/interruption race were fixed before this gate passed.

## Manual QA still required

Broader simulator/device layout matrix, VoiceOver review, camera lenses, capture performance, haptics, Core Motion, Photos integration, hardware safe-area behavior, thermal behavior and real-world performance. Signing, TestFlight and App Store operations are not attempted.
