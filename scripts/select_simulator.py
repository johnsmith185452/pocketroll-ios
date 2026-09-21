"""Choose a real, available iPhone from `xcrun simctl list --json`."""

import json
import sys


def select_iphone(catalog):
    runtimes = {}
    for runtime in catalog.get("runtimes", []):
        if not runtime.get("isAvailable", False):
            continue
        if not runtime.get("identifier", "").startswith("com.apple.CoreSimulator.SimRuntime.iOS-"):
            continue
        version = tuple(int(part) for part in runtime["version"].split("."))
        if version >= (18,):
            runtimes[runtime["identifier"]] = version

    candidates = []
    for runtime_id, devices in catalog.get("devices", {}).items():
        if runtime_id not in runtimes:
            continue
        for device in devices:
            is_iphone = device.get("deviceTypeIdentifier", "").startswith(
                "com.apple.CoreSimulator.SimDeviceType.iPhone-"
            ) or device.get("name", "").startswith("iPhone ")
            if device.get("isAvailable", False) and is_iphone and device.get("udid"):
                candidates.append((runtimes[runtime_id], device["udid"]))

    if not candidates:
        raise ValueError("No available iPhone simulator running iOS 18 or later. Inspect artifacts/simulators.json.")
    return max(candidates)[1]


if __name__ == "__main__":
    try:
        with open(sys.argv[1], encoding="utf-8") as source:
            print(select_iphone(json.load(source)))
    except (IndexError, OSError, ValueError, KeyError) as error:
        print(f"Simulator selection failed: {error}", file=sys.stderr)
        sys.exit(1)
