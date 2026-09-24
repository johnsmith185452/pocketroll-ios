"""Choose a real, available iPhone from `xcrun simctl list --json`."""

import json
import argparse
import sys


def select_iphone(catalog, profile="auto", excluding=None):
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
            if device.get("isAvailable", False) and is_iphone and device.get("udid") and device["udid"] != excluding:
                family = (device.get("deviceTypeIdentifier", "") + " " + device.get("name", "")).lower().replace("-", " ")
                rank = 0
                if profile == "large":
                    rank = 3 if "pro max" in family else 2 if "plus" in family else 1 if "max" in family else 0
                elif profile == "compact":
                    rank = 3 if "iphone se" in family else 2 if "mini" in family else 0 if "pro max" in family or "plus" in family else 1
                candidates.append((runtimes[runtime_id], rank, device["udid"]))

    if not candidates:
        raise ValueError("No available iPhone simulator running iOS 18 or later. Inspect artifacts/simulators.json.")
    return max(candidates)[2]


if __name__ == "__main__":
    try:
        parser = argparse.ArgumentParser(description=__doc__)
        parser.add_argument("catalog")
        parser.add_argument("--profile", choices=["auto", "compact", "large"], default="auto")
        parser.add_argument("--excluding")
        arguments = parser.parse_args()
        with open(arguments.catalog, encoding="utf-8") as source:
            print(select_iphone(json.load(source), arguments.profile, arguments.excluding))
    except (IndexError, OSError, ValueError, KeyError) as error:
        print(f"Simulator selection failed: {error}", file=sys.stderr)
        sys.exit(1)
