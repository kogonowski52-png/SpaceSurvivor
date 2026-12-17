#!/usr/bin/env bash
set -euo pipefail

project="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$project"

python3 tools/verify_admob_manifest.py --check-config
bash tools/prepare_android.sh
(
    cd android/build
    GALAXY_ADMOB_MODE=live bash "$project/tools/retry_maven_central.sh" ./gradlew --console=plain -Pexport_package_name=com.galaxystrike.spacesurvivor \
        :validateGalaxyRelease :processStandardReleaseMainManifest
)
python3 tools/verify_admob_manifest.py \
    android/build/build/intermediates/merged_manifest/standardRelease/processStandardReleaseMainManifest/AndroidManifest.xml
