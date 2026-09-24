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
# Check the export vocabulary on the installed Xcode before owner signing setup.
xcodebuild -help > artifacts/xcodebuild-help.log 2>&1
for option in app-store-connect destination signingStyle signingCertificate provisioningProfiles uploadSymbols manageAppVersionAndBuildNumber -authenticationKeyPath -authenticationKeyID -authenticationKeyIssuerID; do
    if ! grep -Fq -- "$option" artifacts/xcodebuild-help.log; then
        printf 'Installed Xcode help does not list required export option: %s\n' "$option" >&2
        exit 1
    fi
done
echo 'PASS: installed Xcode lists the archive export and App Store Connect options used by release.py.'
python3 scripts/release.py 2>&1 | tee artifacts/release-driver.log
