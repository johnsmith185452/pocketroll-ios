#!/usr/bin/env bash
set -euo pipefail

mkdir -p artifacts
export_attachments() {
    if [[ -d artifacts/Settings.xcresult ]]; then
        xcrun xcresulttool export attachments \
            --path artifacts/Settings.xcresult --output-path artifacts/settings-screenshots \
            > artifacts/Settings-attachments.log 2>&1 || true
    fi
    if [[ -n "${device_id:-}" ]]; then
        container=$(xcrun simctl get_app_container "$device_id" com.endriartono.pocketroll data 2>/dev/null || true)
        if [[ -n "$container" && -f "$container/Library/Caches/AudioTrace.txt" ]]; then
            cp "$container/Library/Caches/AudioTrace.txt" artifacts/audio-diagnostic.log
            cat artifacts/audio-diagnostic.log
        fi
    fi
}
trap export_attachments EXIT

{ sw_vers; xcodebuild -version; xcrun simctl list devices available; } \
    2>&1 | tee artifacts/toolchain.log
if ! command -v xcodegen >/dev/null 2>&1; then brew install xcodegen; fi
xcodegen generate --spec project.yml 2>&1 | tee artifacts/generate.log
xcrun simctl list --json > artifacts/simulators.json
device_id=$(python3 scripts/select_simulator.py artifacts/simulators.json --profile compact)
printf 'Diagnostic simulator: %s\n' "$device_id" | tee artifacts/destinations.log

xcodebuild test -project PocketRoll.xcodeproj -scheme POCKETROLL \
    -configuration Debug -destination "platform=iOS Simulator,id=$device_id" \
    -destination-timeout 120 -derivedDataPath build/DerivedData \
    -resultBundlePath artifacts/Settings.xcresult \
    -parallel-testing-enabled NO \
    -only-testing:PocketRollUITests/SettingsTests/testRelaunchAfterEnablingSoundAndScreenshot \
    CODE_SIGNING_ALLOWED=NO 2>&1 | tee artifacts/settings.log
