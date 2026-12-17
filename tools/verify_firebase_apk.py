"""Verify the Firebase client and opt-in defaults in a configured QA APK."""
import argparse
import json
import re
import subprocess
from pathlib import Path
from zipfile import ZipFile

PACKAGE = "com.galaxystrike.spacesurvivor"


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def dump(aapt2, *args):
    result = subprocess.run([aapt2, "dump", *args], capture_output=True, text=True)
    require(result.returncode == 0, "aapt2 could not inspect the APK.")
    return result.stdout


def configured_resources(path):
    try:
        config = json.loads(path.read_bytes())
        clients = [client for client in config["client"]
                   if client["client_info"].get("android_client_info", {}).get("package_name") == PACKAGE]
        require(len(clients) == 1, f"The configuration must identify one client for {PACKAGE}.")
        expected = {
            "google_app_id": clients[0]["client_info"]["mobilesdk_app_id"],
            "project_id": config["project_info"]["project_id"],
            "gcm_defaultSenderId": config["project_info"]["project_number"],
        }
    except (OSError, ValueError, KeyError, TypeError, AttributeError):
        raise SystemExit("The Firebase configuration is not a valid Android google-services.json.") from None
    require(all(isinstance(value, str) and value.strip() for value in expected.values()),
            "The Firebase app ID, project ID and project number must be present.")
    return expected


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check-config", action="store_true", help="Validate the Firebase client before building.")
    parser.add_argument("--aapt2")
    parser.add_argument("--config", type=Path, required=True)
    parser.add_argument("--apk", type=Path)
    args = parser.parse_args()
    expected = configured_resources(args.config)
    if args.check_config:
        return
    if not args.aapt2 or not args.apk:
        parser.error("--aapt2 and --apk are required when verifying an APK.")
    resources = dump(args.aapt2, "resources", str(args.apk))
    for name, value in expected.items():
        pattern = rf'^    resource \S+ string/{name}\n      \(\) "{re.escape(value)}"$'
        require(re.search(pattern, resources, re.MULTILINE), f"Incorrect compiled Firebase resource: {name}")
    require(re.search(r'^    resource \S+ string/com\.google\.firebase\.crashlytics\.mapping_file_id\n'
                      r'      \(\) "[^"\n]+"$', resources, re.MULTILINE),
            "The Crashlytics build identifier is missing.")

    manifest = dump(args.aapt2, "xmltree", str(args.apk), "--file", "AndroidManifest.xml")
    require(f'package="{PACKAGE}"' in manifest, "Incorrect APK package.")
    for component in ("com.google.firebase.provider.FirebaseInitProvider", "AnalyticsConnectorRegistrar",
                      "CrashlyticsRegistrar"):
        require(component in manifest, f"Missing Firebase component: {component}")
    for name, value in (
        ("firebase_analytics_collection_enabled", "false"),
        ("google_analytics_default_allow_analytics_storage", "false"),
        ("firebase_crashlytics_collection_enabled", "false"),
        ("com.galaxystrike.license_checkout", '"disabled"'),
    ):
        pattern = rf'\bname\(0x[0-9a-f]+\)="{re.escape(name)}"[^\n]*\n[^\n]*\bvalue\(0x[0-9a-f]+\)={value}'
        require(re.search(pattern, manifest), f"Unexpected manifest setting: {name}")
    with ZipFile(args.apk) as archive:
        require(not any(Path(name).name == "google-services.json" for name in archive.namelist()),
                "The raw Firebase configuration is present in the APK.")
    print("Verified Firebase project resources, Analytics and Crashlytics registration, opt-in defaults and disabled checkout.")


if __name__ == "__main__":
    main()
