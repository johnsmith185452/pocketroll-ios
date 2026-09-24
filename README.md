# POCKETROLL

A tiny physical-style camera living inside the iPhone.

Native SwiftUI application for iOS 18 and later, developed from Windows and built on Codemagic macOS runners. The initial camera is **POCKET 01**. Its signature experience is capture → mechanical feedback → photo ejection → development → film choice → save/share → Rolls.

## Current state

Capture, mechanical feedback, photo ejection, development, P400/MILK/MONO films, recoverable Rolls, Camera Shelf, Photos/share export and preferences are implemented. Hardening passed Phase 11 macOS Debug/Release builds and two-iPhone simulator tests. Final icon/launch/links are committed; their Apple checks await the first Codemagic build. Physical iPhone quality remains unverified. Purchases are deferred. See [project status](docs/PROJECT_STATUS.md) for exact evidence and remaining work.

## Working from Windows

The project lives at `%USERPROFILE%\Projects\pocketroll-ios`. Git and GitHub CLI are the only required Windows development tools; this repository uses PowerShell for portable checks.

```powershell
Set-Location "$env:USERPROFILE\Projects\pocketroll-ios"
pwsh -NoProfile -File scripts/check-repository.ps1
git status
```

Windows cannot build or run the iOS application. Start `ios-ci` manually in Codemagic at a candidate commit; it generates the Xcode project, builds without signing, and runs simulator tests. [Codemagic setup](docs/CODEMAGIC.md) and the [Windows workflow](docs/WINDOWS_ONLY_WORKFLOW.md) cover operation and diagnostics.

## Source map

- `project.yml` — authoritative XcodeGen project, schemes and targets.
- `codemagic.yaml` — active macOS validation, archive and manual delivery workflows.
- `PocketRoll/App` — app entry and root composition.
- `PocketRollUITests` — simulator launch checks.
- `scripts` — portable repository checks and macOS CI support.
- `docs` — product, phased plan, decisions, evidence and release gates.

Feature, domain and service directories are added with their first implementation, rather than populated with empty files. Runtime frameworks come from Apple; XcodeGen is a macOS build tool, not an app dependency.

## Apple setup and release

Start with the [Windows-to-TestFlight guide](docs/TESTFLIGHT_GUIDE.md). Its repeatable owner wizard runs in Git Bash:

```bash
cd "$HOME/Projects/pocketroll-ios"
bash scripts/apple-setup.sh
```

It guides the Apple account steps that require the owner and copies signing values directly into Codemagic's encrypted `ios_delivery` group. Do not run it in an agent session or paste credentials into chat. Codemagic has separate manual unsigned archive, signed export and upload workflows. They have not executed on macOS yet. No signed build, TestFlight upload or App Store submission is claimed.

The [store package](docs/APP_STORE_METADATA.md), [privacy draft](docs/PRIVACY_POLICY.md), [support copy](docs/SUPPORT.md) and [release evidence](docs/RELEASE_EVIDENCE.md) record what is ready and what still needs owner/device verification.

## Engineering references

Start with [AGENTS.md](AGENTS.md), [product specification](docs/PRODUCT_SPEC.md), [implementation plan](docs/IMPLEMENTATION_PLAN.md), and [decisions](docs/DECISIONS.md). [Manual device tests](docs/MANUAL_DEVICE_TESTS.md) and the [release checklist](docs/RELEASE_CHECKLIST.md) separate code progress from readiness to ship.

The repository and application are private. No license for redistribution is granted.
