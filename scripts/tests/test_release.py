"""Portable delivery-policy tests. These do not simulate Apple's signing service."""
import copy
from datetime import datetime, timedelta, timezone
import hashlib
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from release import BUNDLE_ID, Signing, export_options, preflight, public_https, validate_profile


class ReleasePolicyTests(unittest.TestCase):
    def setUp(self):
        self.now = datetime(2026, 9, 24, tzinfo=timezone.utc)
        self.team = "ABCDEFGHIJ"
        self.profile = {
            "UUID": "F2FAF30C-F23E-4BFB-B155-61D46696A35C",
            "TeamIdentifier": [self.team], "ExpirationDate": self.now + timedelta(days=30),
            "DeveloperCertificates": [b"test-certificate"],
            "Entitlements": {"application-identifier": self.team + "." + BUNDLE_ID,
                             "com.apple.developer.team-identifier": self.team, "get-task-allow": False},
        }

    def test_unsigned_default_does_not_require_or_activate_signing(self):
        self.assertEqual(preflight({"BUILD_NUMBER": "1"}), ("unsigned", "1"))
        for mode, number in (("automatic", "1"), ("unsigned", "0"), ("unsigned", "1;upload"), ("unsigned", "10000")):
            with self.assertRaises(ValueError):
                preflight({"RELEASE_MODE": mode, "BUILD_NUMBER": number})

    def test_export_and_upload_require_their_own_configuration(self):
        env = {"RELEASE_MODE": "export", "BUILD_NUMBER": "2", "APPLE_TEAM_ID": self.team,
               "IOS_CERTIFICATE_BASE64": "test", "IOS_CERTIFICATE_PASSWORD": "test", "IOS_PROFILE_BASE64": "test",
               "POCKETROLL_PRIVACY_POLICY_URL": "https://developer.apple.com/privacy/", "POCKETROLL_SUPPORT_URL": "https://support.apple.com/"}
        self.assertEqual(preflight(env), ("export", "2"))
        for key in ("APPLE_TEAM_ID", "IOS_CERTIFICATE_BASE64", "IOS_CERTIFICATE_PASSWORD", "IOS_PROFILE_BASE64", "POCKETROLL_PRIVACY_POLICY_URL", "POCKETROLL_SUPPORT_URL"):
            with self.subTest(missing=key), self.assertRaises(ValueError):
                preflight({k: v for k, v in env.items() if k != key})
        env["RELEASE_MODE"] = "upload"
        with self.assertRaisesRegex(ValueError, "API key"):
            preflight(env)

    def test_unpublishable_urls_are_rejected(self):
        self.assertTrue(public_https("https://support.apple.com/en-us"))
        for value in ("", "http://apple.com", "https://example.com/privacy", "https://foo.test", "https://127.0.0.1", "https://[::1]",
                      "https://a:b@apple.com", "https://apple.com:abc", "https://apple.com:8443", "https://apple.com/a b"):
            with self.subTest(value=value):
                self.assertFalse(public_https(value))

    def test_distribution_profile_returns_only_its_certificate_fingerprints(self):
        identifier, certificates = validate_profile(self.profile, self.team, self.now)
        self.assertEqual(identifier, self.profile["UUID"])
        self.assertEqual(certificates, {hashlib.sha1(b"test-certificate").hexdigest().upper()})

    def test_expired_wrong_team_development_and_extra_capabilities_fail(self):
        mutations = [
            lambda p: p.update(ExpirationDate=self.now - timedelta(seconds=1)),
            lambda p: p.update(TeamIdentifier=["OTHERTEAM00"]),
            lambda p: p.update(UUID="-" * 36),
            lambda p: p.update(ProvisionedDevices=["device"]),
            lambda p: p.update(ProvisionsAllDevices=True),
            lambda p: p["Entitlements"].update({"get-task-allow": True}),
            lambda p: p["Entitlements"].update({"application-identifier": self.team + ".*"}),
            lambda p: p["Entitlements"].update({"aps-environment": "production"}),
        ]
        for mutate in mutations:
            profile = copy.deepcopy(self.profile)
            mutate(profile)
            with self.assertRaises(ValueError):
                validate_profile(profile, self.team, self.now)

    def test_export_keeps_the_requested_build_and_upload_is_explicit(self):
        exported = export_options(self.team, self.profile["UUID"], "certificate-sha", False)
        uploaded = export_options(self.team, self.profile["UUID"], "certificate-sha", True)
        self.assertEqual(exported["destination"], "export")
        self.assertEqual(uploaded["destination"], "upload")
        self.assertFalse(uploaded["manageAppVersionAndBuildNumber"])
        self.assertEqual(exported["provisioningProfiles"], {BUNDLE_ID: self.profile["UUID"]})

    def test_cleanup_still_deletes_owned_keychain_if_search_list_restore_fails(self):
        signing = Signing(Path("runner-owned-directory"), {})
        signing.keychain_created = True
        signing.original_keychains = ["original-login.keychain-db"]
        with patch("release.run", side_effect=[RuntimeError("restore failed"), b""]) as command:
            with self.assertRaisesRegex(RuntimeError, "cleanup"):
                signing.cleanup()
            self.assertEqual(command.call_count, 2)
            self.assertEqual(command.call_args.args[0], ["security", "delete-keychain", str(signing.keychain)])


if __name__ == "__main__":
    unittest.main()
