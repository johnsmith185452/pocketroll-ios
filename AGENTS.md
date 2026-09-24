# POCKETROLL engineering constitution

## Start every session

1. Read `docs/PROJECT_STATUS.md`, `docs/KNOWN_ISSUES.md`, and `docs/IMPLEMENTATION_PLAN.md` before choosing work. The current phase and its unfinished gate determine the next action.
2. Read `docs/PRODUCT_SPEC.md` before changing behavior or appearance; read `docs/DECISIONS.md` before changing architecture or adding dependencies.
3. Inspect `git status` and the relevant code before every substantial change. Preserve existing work and unrelated edits.
4. Make a short phase plan, implement a bounded change, then review it against this constitution, the product spec, and phase acceptance criteria.
5. Run available static checks and relevant tests, commit a logical change, push, and inspect macOS CI for that commit. Diagnose failures from logs and repeat until green or genuinely externally blocked.
6. Update project status with evidence and outstanding manual QA. Proceed automatically when the machine gates pass. An unverified result stays PENDING.

## Product and design

POCKETROLL is a tiny physical-style camera inside an iPhone. Its signature is capture, mechanical feedback, physical photo ejection, undeveloped print, development through waiting/holding/shaking, film selection, save/share, and Rolls. Pocket 01 and films P400, MILK, MONO form the usable free core.

The visual language is **NEO-ANALOG INDUSTRIAL MINIMALISM**: deep graphite, warm off-white photo surfaces, restrained type, technical monospace details, minimal accents, precise spacing, subtle depth. The live preview is the focal point. Show essential controls and quiet the interface when they are unnecessary. Animation expresses mass, friction, resistance, and momentum.

Create an original identity. Do not copy Pico Cam layouts, assets, branding, animation, sound, or timing. Avoid generic dashboards, floating cards, excessive pills, gradients, glass effects, childish colors, or cyberpunk styling. This is not a social network, filter marketplace, AI gimmick, or Lightroom-style editor.

## Platform and build authority

- The user's Windows machine is the control center. Use Windows → Git → private GitHub repository → personal Codemagic macOS/Xcode → later TestFlight → physical iPhone.
- Windows may author Swift, run portable checks, maintain Git/GitHub and docs. Only real macOS execution proves Apple compilation, simulator tests, archives, or signing. Only relevant real-device evidence proves hardware behavior.
- Never install unsupported macOS, unofficial Xcode, or virtualization workarounds. Local Swift for Windows is unnecessary.
- `project.yml` is the project source of truth. XcodeGen runs on macOS; generated projects are ignored. Normal CI uses simulator builds without signing credentials or an Apple Developer account.
- `codemagic.yaml` is the Apple build authority. Start `ios-ci` manually on `main` while conserving personal free minutes; inspect its commit, logs, Release audit, unit/UI test counts and screenshots before marking a gate passed. GitHub macOS workflows remain manual historical references.
- CI discovers available iPhone simulators, prints tool versions, preserves diagnostics, and propagates build/test failures. Treat a failed or unexecuted CI gate as incomplete.
- Read `docs/WINDOWS_ONLY_WORKFLOW.md` when operating the repository or diagnosing CI.

## Architecture and code

- Native Swift and SwiftUI, iOS 18 minimum. AVFoundation capture, Core Image processing, Core Motion development, Core Haptics feedback, SwiftData metadata, filesystem images, Photos export. StoreKit 2 only after the core is stable; ActivityKit only for a legitimate Live Activity.
- Prefer Apple SDKs. No Flutter, React Native, Firebase, JavaScript runtime, or initial RevenueCat. Document the need for any third-party dependency in `docs/DECISIONS.md` before adding it. Metal requires profiling evidence.
- Hardware and expensive work belong in services/controllers outside views. Compose small SwiftUI views. Introduce a protocol only at an actual substitution or testing boundary.
- Model mutually exclusive camera stages with an explicit state machine: booting, permissionRequired, ready, focusing, capturing, processing, ejecting, developing, revealed, error. Associate required data with states; reject invalid transitions instead of proliferating booleans.
- Isolate UI state to the main actor. Give capture-session operations one serial owner; avoid blocking the main thread. Keep concurrency boundaries explicit and explain any unsafe isolation exception.
- Reuse expensive contexts, bound image caches and previews, and cancel obsolete work. Never reprocess full-resolution captures on every interactive adjustment.
- Keep original captures immutable and separate from derivatives. Storage changes must preserve recoverability and avoid metadata/file inconsistencies.
- Prefer explicit errors and recoverable states. Avoid force unwraps, silent persistence failures, unexplained timing constants, TODO workarounds, and mocked functionality presented as working hardware.
- Use clear domain names, four-space Swift indentation, concise comments explaining constraints, and no unused scaffolding.

## Interaction, accessibility, privacy

- Development progress is bounded from 0 through 1. Waiting always works; holding is an accessible accelerator and shaking is optional. Development changes fog, contrast, saturation, brightness and detail rather than merely fading opacity.
- Respect Reduce Motion, VoiceOver, Dynamic Type, contrast and approximately 44pt minimum controls. Use safe areas and adaptive geometry. Never hard-code Dynamic Island coordinates or treat the cutout as a button.
- Request camera/Photos access in context and handle restricted/denied access with useful recovery. Default to on-device processing and storage. Read the release checklist before changing privacy declarations or data flows.
- Never store secrets, tokens, private keys, signing certificates, or profiles in Git. Use Codemagic's encrypted `ios_delivery` group for signed builds. Never log secrets or capture contents.

## Gates and tests

- Never begin a dependent phase with failing compilation/tests or a serious unresolved architectural regression. Independent work may continue while physical-device QA is pending.
- Test meaningful state transitions, progress bounds, image invariants, storage recovery and permission/lifecycle behavior as those features arrive. Keep UI smoke tests for launch and core flows. Do not create assertions that only restate implementation constants.
- Review for missing errors/tests, fragile concurrency, force unwraps, huge views, duplicate logic, layout assumptions, full-resolution processing in interaction loops, and generic design before marking code complete.
- Status must separately identify CODE COMPLETE, WINDOWS CHECKS, MACOS CI, SIMULATOR QA, PHYSICAL DEVICE QA, BLOCKERS, and next work. Record CI run URL and commit SHA. Passing CI is not visual or device QA.
- Read `docs/MANUAL_DEVICE_TESTS.md` when hardware behavior needs validation. Camera lenses, capture performance, haptics, motion, Photos, hardware-area layout, thermal behavior, and real performance remain PENDING until tested on an iPhone.

## Autonomy and release

- Make ordinary engineering choices and document them. Continue through phases without repeatedly asking permission. Ask only for authentication, account/payment access, Apple Developer actions, indispensable physical testing, genuinely unresolved product decisions, or irreversible destructive actions.
- Default branch is `main`; use `codex/` for feature branches when needed. Make small logical commits. Never reset hard, clean destructively, force-push, delete existing work, or repurpose unrelated repositories without explicit authorization.
- The GitHub repository must stay private. Use browser-based GitHub CLI authentication and the system credential store; never ask for tokens in chat/source.
- Monetization follows verified core quality. Pocket 01 remains usable for free; future paid cameras/films/frames use StoreKit 2.
- During release preparation, freeze features. Read `docs/RELEASE_CHECKLIST.md`; record PASS, FAIL, or MANUAL ACTION REQUIRED per item. Signing, TestFlight and store submission remain manual/account-dependent until supported by evidence.
