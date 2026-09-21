# Windows-only workflow

## Setup and location

The source repository is `C:\Users\endri\Projects\pocketroll-ios`; the remote is [johnsmith185452/pocketroll-ios](https://github.com/johnsmith185452/pocketroll-ios), private. The original OneDrive task directory is preserved.

Git, PowerShell and GitHub CLI are sufficient on Windows. Official installers, when missing:

```powershell
winget install --id Git.Git --exact --source winget
winget install --id GitHub.cli --exact --source winget
git --version
gh --version
gh auth status
```

If a newly installed `gh` is not on the current process PATH, open a new terminal or invoke `C:\Program Files\GitHub CLI\gh.exe` directly. Use `gh auth login --hostname github.com --git-protocol https --web --scopes workflow` if needed; sign in at GitHub and authorize GitHub CLI. Never paste tokens into chat or source. Verify credential-store use with `gh auth status`; do not choose insecure plaintext storage. See the [official authentication manual](https://cli.github.com/manual/gh_auth_login).

## Edit, check, commit, push

```powershell
Set-Location "$env:USERPROFILE\Projects\pocketroll-ios"
git status
pwsh -NoProfile -File scripts/check-repository.ps1
git diff --check
git diff
# Stage only reviewed paths, then make a logical commit.
git push origin main
gh run list --workflow ios-ci.yml --limit 5
```

The portable check validates required files, whitespace, excluded path policy, XML and JSON. It does not compile Swift or certify the absence of every possible secret. Review the staged diff before committing. The Python simulator-selector tests use only the standard library and run in CI; they may also run on Windows if Python is already present:

```powershell
python -m unittest discover -s scripts/tests -v
```

Do not install a Windows Apple toolchain or attempt to run XcodeGen on Windows. GitHub Actions uses `project.yml` to generate `PocketRoll.xcodeproj` on macOS, prints tool versions, discovers an available iPhone simulator, builds without signing, and runs every test in the shared POCKETROLL scheme.

## Read CI evidence

```powershell
gh run view RUN_ID --json status,conclusion,headSha,url,jobs
gh run view RUN_ID --log-failed
gh run download RUN_ID --dir artifacts
```

Use the run whose `headSha` matches the implementation under review. Inspect failures, fix, push and repeat. Artifacts contain generation/scheme/build/test logs and xcresult bundles; failed early steps may produce only partial logs. Update status with the actual commit and URL. Keep an unexecuted job PENDING/BLOCKED, not PASS.

If GitHub reports billing, permissions, Actions policy or unavailable macOS capacity, preserve that exact external blocker and ask the owner only for the required account action. Do not enable paid usage or weaken repository privacy automatically. Ordinary simulator builds need no Apple certificate, profile or Developer account.

## Device delivery later

A simulator build is not an installable iPhone release. Later phases must register the app, supply signing credentials through GitHub Secrets, create an archive on macOS and upload to TestFlight through the owner's Apple account. Never commit signing material. Physical testing is separately recorded in `MANUAL_DEVICE_TESTS.md`.
