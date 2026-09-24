# Windows-only workflow

The source repository is `C:\Users\endri\Projects\pocketroll-ios`; the remote [johnsmith185452/pocketroll-ios](https://github.com/johnsmith185452/pocketroll-ios) is private. Windows + Codex author code, GitHub stores source, Codemagic supplies macOS/Xcode, and TestFlight plus a physical iPhone supply hardware validation. The original OneDrive task directory is preserved.

## Edit, check, commit, push

```powershell
Set-Location "$env:USERPROFILE\Projects\pocketroll-ios"
git status
pwsh -NoProfile -File scripts/check-repository.ps1
python -m unittest discover -s scripts/tests -v
git diff --check
git diff
# Stage reviewed paths, make a logical commit, then push:
git push origin main
```

The portable check validates required files, whitespace, excluded paths, XML and JSON. It does not compile Swift or certify every possible secret. Use UTF-8 for Windows source/document scripts. Git for Windows, PowerShell and Python are sufficient locally. GitHub CLI is useful for private repository status, but GitHub Actions no longer builds Apple changes automatically.

## Build on Codemagic

Follow [Codemagic setup and operation](CODEMAGIC.md). Start **ios-ci** manually on the current `main` commit after meaningful code changes. Check that Codemagic's source SHA matches the reviewed commit. It generates `PocketRoll.xcodeproj` from `project.yml`, chooses available iPhone simulators, audits the optimized Release bundle, runs unit and UI tests without Apple signing, and preserves useful logs/results/screenshots. Never install an unsupported Windows Apple toolchain or claim Apple compilation from static checks.

On failure, read the first meaningful compiler/test error in the Codemagic build log or artifacts, fix its root cause, commit, push and rerun. Record exact run URL, source SHA and counts in `PROJECT_STATUS.md`. An unexecuted or skipped build stays PENDING. The old GitHub Actions macOS files are dispatch-only references; GitHub run 35974738301 was rejected before runner allocation by account billing and proves nothing about Phase 12 code.

## Device delivery

After current `ios-ci` passes, start **ios-archive** manually for an unsigned iPhoneOS archive. Later, with Apple membership, public support/privacy pages and encrypted `ios_delivery` variables ready, use **ios-export** to prove signing before deliberately starting **ios-testflight**. The [TestFlight guide](TESTFLIGHT_GUIDE.md) covers those account steps. An unsigned archive or signed App Store IPA is not direct iPhone installation; TestFlight processing and [physical device tests](MANUAL_DEVICE_TESTS.md) remain separate gates.
