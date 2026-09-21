# Implementation plan

## Gate used for every phase

Inspect status and current code → state a short plan → implement → self-review against AGENTS/product/acceptance criteria → run Windows checks → commit → push → inspect macOS CI at that SHA → fix failures → record evidence → proceed.

Passing machine gates allow automatic progression. Missing physical-device evidence is tracked separately; independent phases may continue safely. A broken macOS build, broken tests or serious architectural regression stops dependent work. Authentication, billing, Apple account operations and indispensable physical tests may require user action.

| Phase | Deliverable and acceptance criteria | Verification |
| --- | --- | --- |
| 0 | Official Git/gh, secure browser auth, safe local directory, main branch, private remote, constitution/docs, XcodeGen spec, minimal SwiftUI app, CI with dynamic simulator and retained logs | Windows checks, private-repo verification, first real macOS build and launch test |
| 1 | Original graphite/off-white design system, type/spacing/motion tokens, composed shell, camera HUD with few controls | macOS build, UI launch/navigation tests, screenshot review; accessibility checks |
| 2 | Serial AVFoundation owner, permissions, preview, capture, zoom/focus/flash, foreground/background/interruption recovery | Permission/state tests and CI; physical capture/lens/lifecycle QA pending separately |
| 3 | Explicit capture state machine, mechanical shutter interaction, Core Haptics and sound services with fallbacks | Transition/reentrancy/error tests, CI; tactile/audio device review |
| 4 | Adaptive ejection from housing into an undeveloped photo; cancellation-safe state changes; Reduce Motion path | Transition/UI tests, simulator screenshots; compact/large device layout review |
| 5 | Time, hold and Core Motion development feeding one bounded progress model; timer cleanup and accessible completion | Deterministic progress/pause/completion tests, CI; physical shake and VoiceOver QA |
| 6 | Core Image P400/MILK/MONO pipelines, reusable context, orientation normalization, previews and immutable original | Image/orientation/extent/output tests on macOS; reference-image review and device profiling |
| 7 | SwiftData Rolls metadata; originals/derivatives/thumbnails in filesystem; detail, delete, favorite; failure recovery | Storage roundtrip/deletion/recovery tests, CI; relaunch/low-space/manual data-safety QA |
| 8 | Camera Shelf showing Pocket 01 with a small extensible camera definition; no fake purchasable cameras | Definition and selection tests, navigation smoke test, CI |
| 9 | Photos add-only export, share sheet, preferences, permission recovery and privacy disclosures | Export abstraction/error tests, CI; physical Photos/share and permission QA |
| 10 | StoreKit 2 only after stable core is evidenced; keep free camera usable; define product requirements before purchases | StoreKit configuration tests plus sandbox/device purchase/restore QA; defer if stability/account gate unmet |
| 11 | Production hardening: lifecycle, cancellation, memory, recovery, diagnostics and accessibility | Full unit/UI suite, Release simulator build, measured device performance and thermal QA |
| 12 | Original final assets, launch/icon, refined spacing/material/motion/sound | Screenshot matrix, accessibility and device visual/tactile review; no copied assets |
| 13 | Feature freeze; signing and archive workflow, TestFlight preparation | Real signed archive and upload, Apple account actions, device beta acceptance |
| 14 | Feature freeze; App Store metadata/privacy/support, release evidence and submission package | Release checklist, Apple validations, final human account/submission actions |

## Testing strategy

Phase 0 contains an actual simulator launch test and portable tests for simulator selection. Add a unit-test target when domain behavior first exists; wire it into the shared POCKETROLL scheme so the same CI runs all tests. Test boundaries and behavior, not copies of constants. Future coverage prioritizes state transitions, image orientation/invariants, original preservation, filesystem/metadata consistency and permission/lifecycle failures.

CI artifacts must retain useful xcodebuild logs and xcresult bundles even after failure. A UI test can prove an automated interaction, not overall visual polish, real camera availability, haptics or thermal performance. Record those limits explicitly.

## Scope discipline

Create directories with real implementations. Keep each phase in logical commits; do not combine future features into the foundation. New runtime dependencies need a documented reason that Apple SDKs cannot solve the need. Purchases and ActivityKit remain absent until justified by their gates. Release preparation does not introduce new features.
