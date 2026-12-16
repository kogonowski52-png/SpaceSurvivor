#!/usr/bin/env bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
version=4.7.2.stable
template="${1:-${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$version/android_source.zip}"
build="$root/android/build"
marker="$root/android/.build_version"

if [[ ! -f "$template" ]]; then
    printf 'Install the Godot %s export templates or pass the path to android_source.zip.\n' "$version" >&2
    exit 1
fi
if [[ ! -d "$build" ]]; then
    mkdir -p "$build"
    unzip -q "$template" -d "$build"
    printf '%s' "$version" > "$marker"
fi
if [[ ! -f "$marker" || "$(cat "$marker")" != "$version" ]]; then
    printf 'Use the Godot %s Android template. Move the existing android/build directory aside first.\n' "$version" >&2
    exit 1
fi

python3 - "$build" <<'PY'
import json
import os
import re
import sys
from pathlib import Path

build = Path(sys.argv[1])
firebase = os.getenv("GALAXY_FIREBASE_CONFIG")
generated_config = build / "google-services.json"
generated_marker = build / ".galaxy-firebase-generated"
if generated_config.exists() and not generated_marker.is_file():
    raise SystemExit("Move the existing google-services.json outside android/build and set GALAXY_FIREBASE_CONFIG.")
if firebase:
    config = Path(firebase).read_bytes()
    clients = json.loads(config).get("client", [])
    if not any(item.get("client_info", {}).get("android_client_info", {}).get("package_name")
               == "com.galaxystrike.spacesurvivor" for item in clients):
        raise SystemExit("Firebase config must contain an Android client for com.galaxystrike.spacesurvivor.")
    generated_marker.touch()
    generated_config.write_bytes(config)
elif generated_marker.is_file():
    generated_config.unlink(missing_ok=True)
    generated_marker.unlink()
gradle = build / "build.gradle"
application = build / "src/main/AndroidManifest.xml"
wrapper = build / "gradle/wrapper/gradle-wrapper.properties"
hook = "apply from: '../bridge/galaxy.gradle'"
source = gradle.read_text()
firebase_plugins = (
    "    id 'com.google.gms.google-services' version '4.4.4' apply false\n"
    "    id 'com.google.firebase.crashlytics' version '3.0.6' apply false\n"
)
if "id 'com.google.gms.google-services'" not in source:
    source, count = re.subn(r"^plugins \{\n", lambda match: match[0] + firebase_plugins, source, count=1, flags=re.MULTILINE)
    if count != 1:
        raise SystemExit("The Android template is missing its Gradle plugins block.")
if hook not in source:
    source = source.rstrip() + "\n\n" + hook + "\n"
gradle.write_text(source)

manifest = application.read_text()
permission_start = '<!-- Galaxy Strike test SDK permissions -->'
permission_end = '<!-- End Galaxy Strike test SDK permissions -->'
optional_ad_permissions = (
    'com.google.android.gms.permission.AD_ID',
    'android.permission.ACCESS_ADSERVICES_AD_ID',
    'android.permission.ACCESS_ADSERVICES_ATTRIBUTION',
    'android.permission.ACCESS_ADSERVICES_TOPICS',
)
permission_rules = '\n'.join(
    f'    <uses-permission android:name="{name}" tools:node="remove" />'
    for name in optional_ad_permissions
)
permissions = f'    {permission_start}\n{permission_rules}\n    {permission_end}'
if permission_start in manifest:
    pattern = re.escape(permission_start) + r'.*?' + re.escape(permission_end)
    manifest = re.sub(pattern, lambda _match: permissions.strip(), manifest, count=1, flags=re.S)
else:
    manifest, count = re.subn(r'(<manifest\b[^>]*>)', lambda match: match[0] + '\n' + permissions, manifest, count=1)
    if count != 1:
        raise SystemExit("The Android template is missing its manifest root.")
start = '<!-- Galaxy Strike bridge -->'
end = '<!-- End Galaxy Strike bridge -->'
entries = """
        <!-- Galaxy Strike bridge -->
        <meta-data android:name="org.godotengine.plugin.v2.GalaxyCommerce"
            android:value="com.galaxystrike.bridge.GalaxyCommercePlugin" />
        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID"
            android:value="${galaxyAdmobAppId}" />
        <meta-data android:name="com.google.android.gms.ads.DELAY_APP_MEASUREMENT_INIT"
            android:value="true" />
        <meta-data android:name="com.galaxystrike.rewarded_bonus"
            android:value="${galaxyRewardedBonus}" />
        <meta-data android:name="com.galaxystrike.rewarded_double"
            android:value="${galaxyRewardedDouble}" />
        <meta-data android:name="com.galaxystrike.rewarded_revive"
            android:value="${galaxyRewardedRevive}" />
        <meta-data android:name="com.galaxystrike.rewarded_boss"
            android:value="${galaxyRewardedBoss}" />
        <meta-data android:name="com.galaxystrike.rewarded_materials"
            android:value="${galaxyRewardedMaterials}" />
        <meta-data android:name="com.galaxystrike.rewarded_crystals"
            android:value="${galaxyRewardedCrystals}" />
        <meta-data android:name="com.galaxystrike.rewarded_crate"
            android:value="${galaxyRewardedCrate}" />
        <meta-data android:name="com.galaxystrike.rewarded_wheel"
            android:value="${galaxyRewardedWheel}" />
        <meta-data android:name="com.galaxystrike.rewarded_challenge"
            android:value="${galaxyRewardedChallenge}" />
        <meta-data android:name="com.galaxystrike.rewarded_daily_double"
            android:value="${galaxyRewardedDailyDouble}" />
        <meta-data android:name="com.galaxystrike.rewarded_weekly_bonus"
            android:value="${galaxyRewardedWeeklyBonus}" />
        <meta-data android:name="com.galaxystrike.ad_policy"
            android:value="${galaxyAdPolicy}" />
        <meta-data android:name="firebase_analytics_collection_enabled" android:value="false" />
        <meta-data android:name="firebase_crashlytics_collection_enabled" android:value="false" />
        <meta-data android:name="google_analytics_default_allow_analytics_storage" android:value="false" />
        <meta-data android:name="google_analytics_default_allow_ad_storage" android:value="false" />
        <meta-data android:name="google_analytics_default_allow_ad_user_data" android:value="false" />
        <meta-data android:name="google_analytics_default_allow_ad_personalization_signals" android:value="false" />
        <meta-data android:name="google_analytics_adid_collection_enabled" android:value="false" />
        <meta-data android:name="com.galaxystrike.interstitial"
            android:value="${galaxyInterstitial}" />
        <meta-data android:name="com.galaxystrike.purchase_server"
            android:value="${galaxyPurchaseServer}" />
        <meta-data android:name="com.galaxystrike.play_mode"
            android:value="${galaxyPlayMode}" />
        <meta-data android:name="com.galaxystrike.license_checkout"
            android:value="${galaxyLicenseCheckout}" />
        <meta-data android:name="com.galaxystrike.draft_catalog"
            android:value="${galaxyDraftCatalog}" />
        <meta-data android:name="com.galaxystrike.privacy_policy"
            android:value="${galaxyPrivacyPolicy}" />
        <meta-data android:name="com.galaxystrike.ump_debug_device"
            android:value="${galaxyUmpTestDevice}" />
        <meta-data android:name="com.galaxystrike.ump_debug_geography"
            android:value="${galaxyUmpGeography}" />
        <!-- End Galaxy Strike bridge -->
"""
if start in manifest:
    prompt = re.escape(start) + r'.*?' + re.escape(end)
    manifest = re.sub(prompt, lambda _match: entries.strip(), manifest, count=1, flags=re.S)
elif 'org.godotengine.plugin.v2.GalaxyCommerce' not in manifest:
    manifest, count = re.subn(r'(<application\b[^>]*>)', lambda match: match[0] + entries, manifest, count=1)
    if count != 1:
        raise SystemExit("The Godot Android template has no application manifest entry.")
else:
    raise SystemExit("Move the existing android/build aside and reinstall the Android template.")
application.write_text(manifest)

properties = wrapper.read_text()
if "gradle-8.11.1-bin.zip" not in properties:
    raise SystemExit("The project expects the Gradle 8.11.1 wrapper from Godot 4.7.2.")
if "distributionSha256Sum=" not in properties:
    wrapper.write_text(properties.rstrip() + "\ndistributionSha256Sum=f397b287023acdba1e9f6fc5ea72d22dd63669d59ed4a289a29b1a76eee151c6\n")
PY

chmod +x "$build/gradlew"
touch "$build/.gdignore"
printf 'Android bridge prepared in %s\n' "$build"
