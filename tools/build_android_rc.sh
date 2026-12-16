#!/usr/bin/env bash
set -euo pipefail

project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
engine="${GODOT_BIN:-godot}"
variant="${1:-}"
output="${2:-}"
if [[ -z "$output" || "$#" != 2 ]]; then
    printf 'Usage: %s debug output.apk | play output.aab | play-license output.aab | qa-bundle output-unsigned.aab\n' "$0" >&2
    exit 64
fi
output="$(realpath -m -- "$output")"
case "$variant" in
    debug)
        [[ "$output" == *.apk ]]
        export GALAXY_PLAY_MODE=test GALAXY_ADMOB_MODE=test
        unset GALAXY_ENABLE_LICENSE_CHECKOUT GALAXY_ENABLE_DRAFT_CATALOG GALAXY_PURCHASE_SERVER
        preset=Android
        mode=--export-debug
        ;;
    qa-bundle)
        [[ "$output" == *-unsigned.aab ]]
        export GALAXY_PLAY_MODE=test GALAXY_ADMOB_MODE=test
        unset GALAXY_ENABLE_LICENSE_CHECKOUT GALAXY_ENABLE_DRAFT_CATALOG GALAXY_PURCHASE_SERVER
        unset GALAXY_ADMOB_APP_ID GALAXY_PRIVACY_POLICY_URL GALAXY_UMP_DEBUG_DEVICE GALAXY_UMP_DEBUG_GEOGRAPHY
        unset GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
        preset='Android Play Unsigned QA AAB'
        mode=--export-release
        ;;
    play|play-license)
        [[ "$output" == *.aab ]]
        export GALAXY_PLAY_MODE=test
        candidate="$(sed -n 's/^version\/code=//p' "$project/export_presets.cfg" | sort -u)"
        highest_code="${GALAXY_PLAY_HIGHEST_VERSION_CODE:-}"
        if [[ ! "$candidate" =~ ^[0-9]+$ || ! "$highest_code" =~ ^[0-9]+$ ]] ||
            (( 10#$candidate <= 10#$highest_code )); then
            printf 'Confirm the highest versionCode in Play Console and set GALAXY_PLAY_HIGHEST_VERSION_CODE before signing.\n' >&2
            exit 65
        fi
        for setting in GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER \
            GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD GALAXY_PRIVACY_POLICY_URL; do
            if [[ -z "${!setting:-}" ]]; then
                printf 'Signed Play export requires %s.\n' "$setting" >&2
                exit 65
            fi
        done
        if [[ ! -r "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ]]; then
            printf 'Configure the owner upload key.\n' >&2
            exit 65
        fi
        if [[ "$variant" == play-license ]]; then
            export GALAXY_ADMOB_MODE=test
            if [[ -z "${GALAXY_PURCHASE_SERVER:-}" || "${GALAXY_ENABLE_LICENSE_CHECKOUT:-}" != 1 ]]; then
                printf 'License-test AAB requires its HTTPS wallet and explicit license-test flag.\n' >&2
                exit 65
            fi
        else
            export GALAXY_ADMOB_MODE=live
            unset GALAXY_ENABLE_LICENSE_CHECKOUT GALAXY_ENABLE_DRAFT_CATALOG
        fi
        signing_path="$(realpath -- "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH")"
        if [[ "$signing_path" == "$project/"* ]]; then
            printf 'Keep the upload keystore outside the repository.\n' >&2
            exit 65
        fi
        export ANDROID_KEY_PASSWORD="${ANDROID_KEY_PASSWORD:-$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD}"
        keytool="${JAVA_HOME:+$JAVA_HOME/bin/}keytool"
        signer="${JAVA_HOME:+$JAVA_HOME/bin/}jarsigner"
        owner_cert="$("$keytool" -exportcert -alias "$GODOT_ANDROID_KEYSTORE_RELEASE_USER" \
            -keystore "$signing_path" -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD | sha256sum | cut -d' ' -f1)"
        if [[ "$variant" == play && -n "${GALAXY_PLAY_UPLOAD_CERT_SHA256:-}" ]]; then
            expected_cert="${GALAXY_PLAY_UPLOAD_CERT_SHA256//:/}"
            if [[ "${expected_cert,,}" != "$owner_cert" ]]; then
                printf 'The configured key differs from the Play Console upload certificate.\n' >&2
                exit 65
            fi
        fi
        preset='Android Play Unsigned QA AAB'
        mode=--export-release
        ;;
    *)
        printf 'Unknown Android variant. Use debug, play, play-license or qa-bundle.\n' >&2
        exit 64
        ;;
esac
mkdir -p -- "$(dirname -- "$output")"
staging="$(mktemp -d -- "$(dirname -- "$output")/.galaxy-android.XXXXXX")"
trap 'rm -rf -- "$staging"' EXIT
artifact="$staging/$(basename -- "$output")"
cd "$project"
bash tools/prepare_android.sh
(
    unset GODOT_ANDROID_KEYSTORE_RELEASE_PATH GODOT_ANDROID_KEYSTORE_RELEASE_USER
    unset GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD ANDROID_KEY_PASSWORD
    "$engine" --headless --path "$project" --editor --import
    bash tools/retry_maven_central.sh "$engine" --headless --path "$project" "$mode" "$preset" "$artifact"
)
test -s "$artifact"
if [[ "$variant" == play || "$variant" == play-license ]]; then
    "$signer" -keystore "$signing_path" -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD \
        -keypass:env ANDROID_KEY_PASSWORD "$artifact" "$GODOT_ANDROID_KEYSTORE_RELEASE_USER"
    verification="$(LC_ALL=C "$signer" -verify "$artifact")"
    if ! rg -Fxq 'jar verified.' <<<"$verification"; then
        printf 'AAB signature verification failed.\n' >&2
        exit 66
    fi
    bundle_cert="$(LC_ALL=C "$keytool" -printcert -jarfile "$artifact" | awk '/SHA256:/ && !printed {gsub(/:/,"",$2); print tolower($2); printed=1}')"
    if [[ "$owner_cert" != "$bundle_cert" ]]; then
        printf 'AAB signing certificate differs from the owner upload key.\n' >&2
        exit 66
    fi
    printf 'AAB signature matches the owner upload key.\n'
fi
if [[ "$output" == *.aab && -n "${BUNDLETOOL_JAR:-}" ]]; then
    "${JAVA_HOME:+$JAVA_HOME/bin/}java" -jar "$BUNDLETOOL_JAR" validate --bundle="$artifact"
fi
mv -f -- "$artifact" "$output"
