# POCKETROLL

A tiny physical-style camera living inside the iPhone.

Native SwiftUI application for iOS 18 and later, developed from Windows and built on real macOS GitHub Actions runners. The initial camera is **POCKET 01**. Its signature experience is capture → mechanical feedback → photo ejection → development → film choice → save/share → Rolls.

## Current state

Capture, mechanical feedback, photo ejection, development, P400/MILK/MONO films, recoverable Rolls, Camera Shelf, Photos/share export and preferences are implemented. Phases 0–9 passed macOS builds and automated tests. Physical iPhone quality and integrations remain unverified. Purchases are deferred; hardening, final assets and release preparation are next. See [project status](docs/PROJECT_STATUS.md) for exact evidence and remaining work.

## Working from Windows

The project lives at `%USERPROFILE%\Projects\pocketroll-ios`. Git and GitHub CLI are the only required Windows development tools; this repository uses PowerShell for portable checks.

```powershell
Set-Location "$env:USERPROFILE\Projects\pocketroll-ios"
pwsh -NoProfile -File scripts/check-repository.ps1
git status
gh run list --workflow ios-ci.yml --limit 5
```

Windows cannot build or run the iOS application. Pushing application changes starts the macOS workflow, which generates the Xcode project, builds without signing, and runs simulator tests. [Workflow details](docs/WINDOWS_ONLY_WORKFLOW.md) include troubleshooting and credential handling.

## Source map

- `project.yml` — authoritative XcodeGen project, schemes and targets.
- `PocketRoll/App` — app entry and root composition.
- `PocketRollUITests` — simulator launch checks.
- `scripts` — portable repository checks and macOS CI support.
- `docs` — product, phased plan, decisions, evidence and release gates.

Feature, domain and service directories are added with their first implementation, rather than populated with empty files. Runtime frameworks come from Apple; XcodeGen is a macOS build tool, not an app dependency.

## Engineering references

Start with [AGENTS.md](AGENTS.md), [product specification](docs/PRODUCT_SPEC.md), [implementation plan](docs/IMPLEMENTATION_PLAN.md), and [decisions](docs/DECISIONS.md). [Manual device tests](docs/MANUAL_DEVICE_TESTS.md) and the [release checklist](docs/RELEASE_CHECKLIST.md) separate code progress from readiness to ship.

The repository and application are private. No license for redistribution is granted.
