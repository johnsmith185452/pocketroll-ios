#!/usr/bin/env bash
set -euo pipefail

mkdir -p artifacts

export_attachments() {
    local result
    local output
    for result in Tests Layout; do
        if [[ -d "artifacts/${result}.xcresult" ]]; then
            if [[ "$result" == Tests ]]; then output=artifacts/screenshots; else output=artifacts/layout-screenshots; fi
            xcrun xcresulttool export attachments \
                --path "artifacts/${result}.xcresult" --output-path "$output" \
                > "artifacts/${result}-attachments.log" 2>&1 || true
        fi
    done
}
trap export_attachments EXIT

{ sw_vers; xcodebuild -version; swift --version; xcrun simctl list devices available; } \
    2>&1 | tee artifacts/toolchain.log

if ! command -v xcodegen >/dev/null 2>&1; then brew install xcodegen; fi
xcodegen --version | tee artifacts/xcodegen-version.log
python3 -m unittest discover -s scripts/tests -v 2>&1 | tee artifacts/portable-tests.log
xcodegen generate --spec project.yml 2>&1 | tee artifacts/generate.log
xcodebuild -list -project PocketRoll.xcodeproj 2>&1 | tee artifacts/schemes.log
for expected in PocketRoll PocketRollTests PocketRollUITests POCKETROLL; do
    grep -Eq "^[[:space:]]+${expected}[[:space:]]*$" artifacts/schemes.log || {
        echo "Missing generated target or scheme: $expected" >&2
        exit 1
    }
done

xcrun simctl list --json > artifacts/simulators.json
device_id=$(python3 scripts/select_simulator.py artifacts/simulators.json --profile compact) || {
    cat artifacts/simulators.json
    exit 1
}
second_id=$(python3 scripts/select_simulator.py artifacts/simulators.json --profile large --excluding "$device_id") || {
    cat artifacts/simulators.json
    exit 1
}
printf 'Primary: %s\nSecondary: %s\n' "$device_id" "$second_id" | tee artifacts/destinations.log
destination="platform=iOS Simulator,id=$device_id"
secondary="platform=iOS Simulator,id=$second_id"

xcodebuild build -project PocketRoll.xcodeproj -scheme POCKETROLL \
    -configuration Release -destination "$destination" \
    -derivedDataPath build/DerivedData -resultBundlePath artifacts/Release.xcresult \
    CODE_SIGNING_ALLOWED=NO 2>&1 | tee artifacts/release.log
python3 scripts/audit_release.py \
    build/DerivedData/Build/Products/Release-iphonesimulator/PocketRoll.app \
    2>&1 | tee artifacts/release-audit.log

xcodebuild test -project PocketRoll.xcodeproj -scheme POCKETROLL \
    -configuration Debug -destination "$destination" -destination-timeout 120 \
    -derivedDataPath build/DerivedData -resultBundlePath artifacts/Tests.xcresult \
    -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO \
    2>&1 | tee artifacts/tests.log

xcrun simctl shutdown all
xcodebuild test -project PocketRoll.xcodeproj -scheme POCKETROLL \
    -configuration Debug -destination "$secondary" -destination-timeout 120 \
    -derivedDataPath build/DerivedData -resultBundlePath artifacts/Layout.xcresult \
    -parallel-testing-enabled NO \
    -only-testing:PocketRollUITests/AppLaunchTests \
    -only-testing:PocketRollUITests/ExportInteractionTests \
    CODE_SIGNING_ALLOWED=NO 2>&1 | tee artifacts/layout.log
