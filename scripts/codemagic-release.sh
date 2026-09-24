#!/usr/bin/env bash
set -euo pipefail

mkdir -p artifacts
{ sw_vers; xcodebuild -version; swift --version; } 2>&1 | tee artifacts/toolchain.log

# Codemagic's project-wide counter is distinct across archive, export and upload workflows.
export BUILD_NUMBER="${PROJECT_BUILD_NUMBER:?Codemagic project build number is required}"
printf 'Release mode: %s; project build number: %s\n' "${RELEASE_MODE:?}" "$BUILD_NUMBER"

if ! command -v xcodegen >/dev/null 2>&1; then brew install xcodegen; fi
xcodegen --version | tee artifacts/xcodegen-version.log
python3 -m unittest discover -s scripts/tests -v 2>&1 | tee artifacts/portable-tests.log
xcodegen generate --spec project.yml 2>&1 | tee artifacts/generate.log
xcodebuild -list -project PocketRoll.xcodeproj 2>&1 | tee artifacts/schemes.log
grep -Eq '^[[:space:]]+POCKETROLL[[:space:]]*$' artifacts/schemes.log || {
    echo 'Missing generated POCKETROLL scheme.' >&2
    exit 1
}
python3 scripts/release.py 2>&1 | tee artifacts/release-driver.log
