"""Audit the real built Release app; never substitute source checks for a build."""

import pathlib
import plistlib
import sys


def audit(app):
    with (app / "Info.plist").open("rb") as source:
        info = plistlib.load(source)
    assert info["CFBundleIdentifier"] == "com.endriartono.pocketroll", "Unexpected bundle ID"
    assert info["MinimumOSVersion"] == "18.0", "Unexpected minimum OS"
    assert info.get("NSCameraUsageDescription"), "Missing camera purpose string"
    assert info.get("NSPhotoLibraryAddUsageDescription"), "Missing add-only Photos purpose string"
    assert not info.get("NSPhotoLibraryUsageDescription"), "Photos read access is outside the scope"
    assert not info.get("UIBackgroundModes"), "No background mode is needed"
    assert info.get("UIDeviceFamily") == [1], f"Initial release targets iPhone; got {info.get('UIDeviceFamily')}"
    assert info.get("CFBundleShortVersionString") == "1.0.0", "Unexpected release version"
    assert info.get("ITSAppUsesNonExemptEncryption") is False, "Review encryption declaration"
    assert info.get("UILaunchScreen", {}).get("UIColorName") == "LaunchBackground", "Missing graphite launch color"
    assert info.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {}).get("CFBundleIconName") == "AppIcon", "Missing compiled app icon"
    assert (app / "Assets.car").is_file(), "Asset catalog was not bundled"
    binary = (app / info["CFBundleExecutable"]).read_bytes()
    for fixture in [b"--ui-test-camera", b"SIMULATOR TEST FRAME", b"UITestCaptures", b"SimulatorCaptureFixture"]:
        assert fixture not in binary, "Simulator fixture leaked into Release"
    with (app / "PrivacyInfo.xcprivacy").open("rb") as source:
        privacy = plistlib.load(source)
    assert privacy["NSPrivacyTracking"] is False
    assert privacy["NSPrivacyCollectedDataTypes"] == []
    reasons = {item["NSPrivacyAccessedAPIType"]: set(item["NSPrivacyAccessedAPITypeReasons"])
               for item in privacy["NSPrivacyAccessedAPITypes"]}
    assert reasons == {
        "NSPrivacyAccessedAPICategoryFileTimestamp": {"C617.1"},
        "NSPrivacyAccessedAPICategoryUserDefaults": {"CA92.1"},
    }, "Review the privacy declaration when APIs change"
    assert (app / "pocket-shutter.wav").is_file(), "Missing original sound"
    print("PASS: built Release identity, icon/launch assets, purpose strings, privacy manifest and excluded test fixtures.")
    print("This audit does not prove device performance, signing or App Store acceptance.")


if __name__ == "__main__":
    audit(pathlib.Path(sys.argv[1]))
