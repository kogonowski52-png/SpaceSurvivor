"""Verify the six configured rewarded placements in a release manifest."""
import os
import sys
import xml.etree.ElementTree as ET

ANDROID = "{http://schemas.android.com/apk/res/android}"
PLACEMENTS = ("crystals", "crate", "wheel", "challenge", "daily_double", "weekly_bonus")


def main():
    manifest = ET.parse(sys.argv[1]).getroot()
    if manifest.get("package") != "com.galaxystrike.spacesurvivor":
        raise SystemExit("Incorrect Android package for AdMob.")
    metadata = {
        item.get(ANDROID + "name"): item.get(ANDROID + "value")
        for item in manifest.findall("application/meta-data")
    }
    for placement in PLACEMENTS:
        variable = "GALAXY_ADMOB_REWARDED_" + placement.upper()
        expected = os.environ.get(variable)
        if not expected or metadata.get("com.galaxystrike.rewarded_" + placement) != expected:
            raise SystemExit(f"Incorrect Android manifest value for {variable}.")
    for flag in ("license_checkout", "draft_catalog"):
        if metadata.get("com.galaxystrike." + flag) != "disabled":
            raise SystemExit(f"Checkout flag is not disabled: {flag}.")
    print("Verified all six rewarded placements and disabled checkout.")


if __name__ == "__main__":
    main()
