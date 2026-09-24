"""Manual macOS archive/export driver. Unsigned is the default; never submits for review."""

import base64
from datetime import datetime, timezone
import hashlib
import os
from pathlib import Path
import plistlib
import re
import secrets
import shlex
import subprocess
import sys
import tempfile
import uuid
from urllib.parse import urlsplit

BUNDLE_ID = "com.endriartono.pocketroll"
LINK_KEYS = ("POCKETROLL_PRIVACY_POLICY_URL", "POCKETROLL_SUPPORT_URL")


def public_https(value):
    try:
        url = urlsplit(value)
        host = (url.hostname or "").lower().rstrip(".")
        return (url.scheme == "https" and "." in host and not url.username and not url.password
                and url.port in (None, 443) and not any(c.isspace() for c in value)
                and not re.fullmatch(r"[\d.]+", host)
                and not any(host == h or host.endswith("." + h) for h in
                            ("example.com", "example.org", "example.net", "localhost", "test", "invalid", "local")))
    except ValueError:
        return False


def preflight(env):
    mode = env.get("RELEASE_MODE", "unsigned")
    if mode not in {"unsigned", "export", "upload"}:
        raise ValueError("Choose unsigned, export or upload.")
    number = env.get("BUILD_NUMBER", "")
    if not re.fullmatch(r"[1-9][0-9]{0,3}", number):
        raise ValueError("Build number must be an integer from 1 through 9999, unused for this version.")
    if mode != "unsigned":
        for key in ("IOS_CERTIFICATE_BASE64", "IOS_CERTIFICATE_PASSWORD", "IOS_PROFILE_BASE64", "APPLE_TEAM_ID"):
            if not env.get(key):
                raise ValueError(f"Configure {key} before signed delivery.")
        if not re.fullmatch(r"[A-Z0-9]{10}", env["APPLE_TEAM_ID"]):
            raise ValueError("APPLE_TEAM_ID must be the ten-character team identifier.")
        for key in LINK_KEYS:
            if not public_https(env.get(key, "")):
                raise ValueError(f"Configure a real public HTTPS {key} before signed delivery.")
    if mode == "upload":
        if not re.fullmatch(r"[A-Z0-9]{10}", env.get("ASC_KEY_ID", "")):
            raise ValueError("Configure the Team API key ID before upload.")
        if not re.fullmatch(r"[A-Fa-f0-9-]{36}", env.get("ASC_ISSUER_ID", "")):
            raise ValueError("Configure the Team API issuer ID before upload.")
        if "BEGIN PRIVATE KEY" not in env.get("ASC_PRIVATE_KEY", ""):
            raise ValueError("Configure the downloaded Team API private key before upload.")
    return mode, number


def validate_profile(profile, team, now=None):
    now = now or datetime.now(timezone.utc)
    expiry = profile.get("ExpirationDate")
    if not isinstance(expiry, datetime):
        raise ValueError("The provisioning profile is expired or has no expiry.")
    expiry = expiry.replace(tzinfo=timezone.utc) if expiry.tzinfo is None else expiry.astimezone(timezone.utc)
    if expiry <= now:
        raise ValueError("The provisioning profile is expired or has no expiry.")
    if profile.get("TeamIdentifier") != [team]:
        raise ValueError("The provisioning profile belongs to a different team.")
    identifier = profile.get("UUID", "")
    if not isinstance(identifier, str):
        raise ValueError("Invalid provisioning profile UUID.")
    try:
        parsed_id = str(uuid.UUID(identifier))
    except (ValueError, AttributeError):
        parsed_id = ""
    if parsed_id != identifier.lower():
        raise ValueError("Invalid provisioning profile UUID.")
    entitlements = profile.get("Entitlements", {})
    if entitlements.get("application-identifier") != team + "." + BUNDLE_ID:
        raise ValueError("The provisioning profile must match the explicit POCKETROLL App ID.")
    if entitlements.get("com.apple.developer.team-identifier") != team:
        raise ValueError("The profile entitlement team does not match.")
    if entitlements.get("get-task-allow") is not False or profile.get("ProvisionedDevices") or profile.get("ProvisionsAllDevices"):
        raise ValueError("Use an App Store Connect distribution profile, not development, ad hoc or enterprise.")
    allowed = {"application-identifier", "com.apple.developer.team-identifier", "get-task-allow", "keychain-access-groups", "beta-reports-active"}
    if set(entitlements) - allowed:
        raise ValueError("Unexpected profile capabilities require review before delivery.")
    certs = profile.get("DeveloperCertificates", [])
    if not certs or not all(isinstance(cert, bytes) for cert in certs):
        raise ValueError("The profile has no distribution certificate.")
    return identifier, {hashlib.sha1(cert).hexdigest().upper() for cert in certs}


def export_options(team, profile_id, identity, upload):
    return {"method": "app-store-connect", "destination": "upload" if upload else "export",
            "teamID": team, "signingStyle": "manual", "signingCertificate": identity,
            "provisioningProfiles": {BUNDLE_ID: profile_id}, "uploadSymbols": True,
            "manageAppVersionAndBuildNumber": False, "stripSwiftSymbols": True}


def run(command, log=None):
    # Never echo commands: security import receives a password argument.
    if log:
        with Path(log).open("w", encoding="utf-8") as output:
            result = subprocess.run(command, stdout=output, stderr=subprocess.STDOUT)
        if result.returncode:
            raise RuntimeError(f"{Path(command[0]).name} failed; inspect {log}.")
        return b""
    result = subprocess.run(command, capture_output=True)
    if result.returncode:
        raise RuntimeError(f"{Path(command[0]).name} failed during signing setup; check credential validity and profile/certificate pairing.")
    return result.stdout


class Signing:
    def __init__(self, directory, env):
        self.directory, self.env = directory, env
        self.keychain = directory / "pocketroll.keychain-db"
        self.installed_profile = None
        self.keychain_created = False
        self.original_keychains = None

    def install(self):
        certificate = self.directory / "distribution.p12"
        profile_file = self.directory / "distribution.mobileprovision"
        for key, path in (("IOS_CERTIFICATE_BASE64", certificate), ("IOS_PROFILE_BASE64", profile_file)):
            try:
                path.write_bytes(base64.b64decode(self.env[key], validate=True))
                path.chmod(0o600)
            except (ValueError, OSError):
                raise ValueError(f"Invalid Base64 or unreadable signing material in {key}.") from None
        profile = plistlib.loads(run(["security", "cms", "-D", "-i", str(profile_file)]))
        profile_id, fingerprints = validate_profile(profile, self.env["APPLE_TEAM_ID"])
        password = secrets.token_urlsafe(32)
        self.original_keychains = shlex.split(run(["security", "list-keychains", "-d", "user"]).decode())
        run(["security", "create-keychain", "-p", password, str(self.keychain)])
        self.keychain_created = True
        run(["security", "list-keychains", "-d", "user", "-s", str(self.keychain)] + self.original_keychains)
        run(["security", "set-keychain-settings", "-lut", "21600", str(self.keychain)])
        run(["security", "unlock-keychain", "-p", password, str(self.keychain)])
        run(["security", "import", str(certificate), "-P", self.env["IOS_CERTIFICATE_PASSWORD"], "-A", "-t", "cert", "-f", "pkcs12", "-k", str(self.keychain)])
        run(["security", "set-key-partition-list", "-S", "apple-tool:,apple:", "-k", password, str(self.keychain)])
        identities = run(["security", "find-identity", "-v", "-p", "codesigning", str(self.keychain)]).decode()
        matching = [fingerprint for fingerprint in fingerprints if re.search(fingerprint + r' "(?:Apple Distribution|iPhone Distribution):', identities)]
        if len(matching) != 1:
            raise ValueError("The P12 must contain the valid distribution identity and private key selected in this profile.")
        profile_dir = Path.home() / "Library/MobileDevice/Provisioning Profiles"
        profile_dir.mkdir(parents=True, exist_ok=True)
        destination = profile_dir / (profile_id + ".mobileprovision")
        # Do not replace an existing runner profile; cleanup owns only the file created here.
        with destination.open("xb") as output:
            self.installed_profile = destination
            output.write(profile_file.read_bytes())
        return profile_id, matching[0]

    def cleanup(self):
        actions = []
        if self.installed_profile:
            actions.append(lambda: self.installed_profile.unlink(missing_ok=True))
        if self.keychain_created:
            if self.original_keychains is not None:
                actions.append(lambda: run(["security", "list-keychains", "-d", "user", "-s"] + self.original_keychains))
            actions.append(lambda: run(["security", "delete-keychain", str(self.keychain)]))
        failed = False
        for action in actions:
            try:
                action()
            except (OSError, RuntimeError):
                failed = True
        if failed:
            raise RuntimeError("A signing cleanup operation failed. The hosted runner must be discarded after this job.")


def main():
    mode, number = preflight(os.environ)
    if sys.platform != "darwin":
        raise RuntimeError("Archive execution requires the macOS GitHub Actions runner.")
    from audit_release import audit
    artifacts = Path("artifacts")
    artifacts.mkdir(exist_ok=True)
    archive = artifacts / "PocketRoll.xcarchive"
    if archive.exists():
        raise ValueError("Archive output already exists; use a fresh runner.")
    with tempfile.TemporaryDirectory(prefix="pocketroll-signing-", dir=os.environ.get("RUNNER_TEMP")) as temporary:
        directory = Path(temporary)
        signing = Signing(directory, os.environ)
        try:
            settings = ["CURRENT_PROJECT_VERSION=" + number]
            for key in LINK_KEYS:
                settings.append(key + "=" + os.environ.get(key, ""))
            if mode == "unsigned":
                settings += ["CODE_SIGNING_ALLOWED=NO"]
            else:
                print("Validating and installing distribution signing material.", flush=True)
                profile_id, identity = signing.install()
                settings += ["CODE_SIGN_STYLE=Manual", "DEVELOPMENT_TEAM=" + os.environ["APPLE_TEAM_ID"],
                             "CODE_SIGN_IDENTITY=" + identity, "PROVISIONING_PROFILE_SPECIFIER=" + profile_id,
                             "OTHER_CODE_SIGN_FLAGS=--keychain " + str(signing.keychain)]
            print(f"Creating {mode} iPhone Release archive, build {number}.", flush=True)
            run(["xcodebuild", "archive", "-project", "PocketRoll.xcodeproj", "-scheme", "POCKETROLL",
                 "-configuration", "Release", "-destination", "generic/platform=iOS", "-archivePath", str(archive),
                 "-derivedDataPath", "build/ArchiveDerivedData", "-resultBundlePath", "artifacts/Archive.xcresult"] + settings,
                artifacts / "archive.log")
            app = archive / "Products/Applications/PocketRoll.app"
            audit(app)
            info = plistlib.loads((app / "Info.plist").read_bytes())
            if info.get("CFBundleSupportedPlatforms") != ["iPhoneOS"] or info.get("CFBundleVersion") != number:
                raise ValueError("Archive platform or build number does not match requested delivery.")
            if mode != "unsigned":
                for key in ("PocketRollPrivacyPolicyURL", "PocketRollSupportURL"):
                    if not public_https(info.get(key, "")):
                        raise ValueError("The signed app must contain its public support and privacy URLs.")
            architectures = run(["lipo", "-archs", str(app / "PocketRoll")]).decode().strip()
            if "arm64" not in architectures.split():
                raise ValueError("The device archive must contain arm64.")
            print("PASS: actual iPhoneOS Release archive and arm64 executable.", flush=True)
            if mode != "unsigned":
                run(["codesign", "--verify", "--deep", "--strict", str(app)])
                entitlements = plistlib.loads(run(["codesign", "-d", "--entitlements", ":-", str(app)]))
                if entitlements.get("get-task-allow", False) or entitlements.get("application-identifier") != os.environ["APPLE_TEAM_ID"] + "." + BUNDLE_ID:
                    raise ValueError("Signed application has unexpected identity or debug entitlement.")
                options = directory / "ExportOptions.plist"
                options.write_bytes(plistlib.dumps(export_options(os.environ["APPLE_TEAM_ID"], profile_id, identity, mode == "upload")))
                command = ["xcodebuild", "-exportArchive", "-archivePath", str(archive),
                           "-exportPath", "artifacts/export", "-exportOptionsPlist", str(options)]
                if mode == "upload":
                    key = directory / ("AuthKey_" + os.environ["ASC_KEY_ID"] + ".p8")
                    key.write_text(os.environ["ASC_PRIVATE_KEY"])
                    key.chmod(0o600)
                    command += ["-allowProvisioningUpdates", "-authenticationKeyPath", str(key),
                                "-authenticationKeyID", os.environ["ASC_KEY_ID"], "-authenticationKeyIssuerID", os.environ["ASC_ISSUER_ID"]]
                print("Exporting signed archive" + (" and uploading to App Store Connect." if mode == "upload" else "."), flush=True)
                run(command, artifacts / "export.log")
                print("PASS: xcodebuild export completed. Apple processing and physical installation still require verification.", flush=True)
            else:
                print("Unsigned archive is build evidence only; it cannot be installed on an iPhone.", flush=True)
        finally:
            signing.cleanup()


if __name__ == "__main__":
    try:
        main()
    except (ValueError, RuntimeError) as error:
        print(f"Release stopped: {error}", file=sys.stderr)
        sys.exit(1)
