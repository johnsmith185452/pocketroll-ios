# Project status

Updated: 2026-09-24

## Current phase: 7 — Rolls and persistence

| Gate | Status | Evidence |
| --- | --- | --- |
| CODE COMPLETE | STORAGE IMPLEMENTED; VISUAL FIX UNDER DIAGNOSIS | SwiftData archive, capture journals, stable 24-exposure rolls, contact sheets/detail/film/favorite/delete, disk thumbnails and interrupted-operation recovery |
| WINDOWS CHECKS | PASS | Repository, whitespace, JSON/XML and excluded-path checks passed; no TODO workarounds or forced unwraps/casts found |
| MACOS CI | IN PROGRESS — DIAGNOSTIC | Run 35962452600 at `8023c60`: app build passed; 39 unit tests (including new grain bounds) and 5 UI tests pending. Prior runs passed 38 unit tests; Rolls UI needed explicit accessibility grouping and fully visible test controls |
| SIMULATOR QA | IN PROGRESS | Contact sheet and detail reviewed. Bright grain speckles require correction (F003). Empty-Rolls grouping/deletion after relaunch awaits rerun |
| PHYSICAL DEVICE QA | PENDING | No device tests performed |
| BLOCKERS | NONE | Private-repository macOS CI executed successfully |

## Completed setup

- Existing Git 2.53.0.windows.1 and PowerShell 7.6.5 verified.
- Official GitHub CLI 2.101.0 installed using winget; authenticated as `johnsmith185452` using browser flow and Windows keyring.
- Local repository initialized on `main` at `C:\Users\endri\Projects\pocketroll-ios`.
- [Private GitHub repository](https://github.com/johnsmith185452/pocketroll-ios) created and `origin` configured; privacy verified through GitHub CLI.
- No Swift/Xcode/macOS installed on Windows. No signing credentials requested or stored.

## NEXT WORK

First unfinished gate: inspect CI for the Rolls scrolling regression and flat-field grain diagnostic, then fix confirmed issues and checkpoint Phase 7. Run 35961675676 again passed build and all 38 unit tests, but its UI flow missed the offscreen delete control before reaching the empty-state check. The test now scrolls controls fully inside the screen and waits for the confirmation dialog. Rolls screenshots exposed bright grain speckles; a new 128/360px uniform-midtone image test measures the pipeline before any recipe change. Failure evidence is run 35960488723: Rolls displayed 0 kept and both empty-state labels, but lacked the container queried by the UI test. No storage failure or lingering detail route was found. The unchanged failed assertion remains the regression check; deletion is additionally checked after another relaunch. The eight archive tests cover real database reload, roll boundaries, journals/legacy recovery, interrupted deletes, missing files, metadata write failure and thumbnail cleanup. The new UI flow captures, changes film, favorites, relaunches and deletes. Once Phase 7 passes, checkpoint and proceed to Phase 8 Camera Shelf. Physical QA remains pending.

## Passed phase evidence

- Phase 0: [run 35587431914](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35587431914), commit `c05b3c078ebf89502e1b744605a330960f50fd86`: unsigned build and 1 simulator UI test passed; four portable simulator-selector tests passed.
- Phase 1: [run 35589592568](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35589592568), commit `d20bdb8e133a6c250aefb401a0493da69041d638`: unsigned build, 2 UI tests, screenshot export and Codex screenshot review passed. macOS 26.6.2, Xcode 26.6, Swift 6.3.3, XcodeGen 2.46.0.
- Phase 2: [run 35591875477](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35591875477), commit `0826ebedbfbe2484038befdbe9f89d6f1475bcbd`: unsigned build, 9 unit tests and 2 UI tests passed; permission-screen screenshots reviewed. Capture-settings isolation and a startup/interruption race were fixed before this gate passed.
- Phase 3: [run 35593541614](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35593541614), commit `9b9c068fd478c1674d569acceb37a15bb0807f99`: unsigned build, 14 unit tests and 2 UI tests passed; the original WAV is bundled and decodable. Hardware feedback remains pending.
- Phase 4: [run 35597060396](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35597060396), commit `4c4c925cb81cf0da308c1daec2716e0c9b0a4c01`: unsigned build, 14 unit tests and 4 UI tests passed, including three consecutive normal-motion captures. Normal/Reduce Motion final screenshots reviewed; next-photo action visible. An initial missed simulator tap did not recur on an unchanged repeat or the final run; its exact cause is unconfirmed.
- Phase 5: [run 35598590758](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35598590758), commit `4cdacfd6fc2b9735ede52f1f5ce0fb86fd1c7524`: unsigned build, 24 unit tests and 4 UI tests passed. Developing-print screenshot reviewed; hold control and progress visible. Real sensor response and VoiceOver remain pending.

- Phase 6: [run 35600435606](https://github.com/johnsmith185452/pocketroll-ios/actions/runs/35600435606), commit `6cda89bcd7cd4d0fcef4cfb2d42d5b86abfa3421`: unsigned build, 29 unit tests and 4 UI tests passed. P400/MILK/MONO screenshots and visible print controls reviewed on 2026-09-24 after recovery from a usage-limited session. Initial typed tone-curve point mismatch fixed before this pass. Reference-photo quality and device profiling remain pending.

## Manual QA still required

Broader simulator/device layout matrix, VoiceOver review, camera lenses, capture performance, haptics, Core Motion, Photos integration, hardware safe-area behavior, thermal behavior and real-world performance. Signing, TestFlight and App Store operations are not attempted.
