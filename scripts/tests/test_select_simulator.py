import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from select_simulator import select_iphone


def runtime(version, available=True):
    return {
        "identifier": "com.apple.CoreSimulator.SimRuntime.iOS-" + version.replace(".", "-"),
        "version": version,
        "isAvailable": available,
    }


def device(udid, name="iPhone available model", available=True):
    return {"udid": udid, "name": name, "isAvailable": available}


class SimulatorSelectionTests(unittest.TestCase):
    def test_chooses_newest_supported_available_runtime(self):
        older, newer = runtime("18.5"), runtime("26.0")
        catalog = {
            "runtimes": [older, newer],
            "devices": {
                older["identifier"]: [device("older")],
                newer["identifier"]: [device("newer"), device("tablet", name="iPad Pro")],
            },
        }
        self.assertEqual(select_iphone(catalog), "newer")

    def test_rejects_unavailable_devices_old_ios_and_unavailable_runtimes(self):
        old, current, missing = runtime("17.5"), runtime("18.0"), runtime("26.0", False)
        catalog = {
            "runtimes": [old, current, missing],
            "devices": {
                old["identifier"]: [device("too-old")],
                current["identifier"]: [device("missing", available=False)],
                missing["identifier"]: [device("runtime-missing")],
            },
        }
        with self.assertRaisesRegex(ValueError, "No available iPhone"):
            select_iphone(catalog)

    def test_identifies_renamed_iphone_by_device_type(self):
        current = runtime("18.0")
        phone = device("renamed", name="CI test phone")
        phone["deviceTypeIdentifier"] = "com.apple.CoreSimulator.SimDeviceType.iPhone-16"
        self.assertEqual(select_iphone({
            "runtimes": [current], "devices": {current["identifier"]: [phone]},
        }), "renamed")

    def test_fails_clearly_for_empty_catalog(self):
        with self.assertRaisesRegex(ValueError, "No available iPhone"):
            select_iphone({})


if __name__ == "__main__":
    unittest.main()
