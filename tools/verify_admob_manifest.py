"""Verify the six configured rewarded placements in a release manifest."""
import os
import re
import sys
import xml.etree.ElementTree as ET

ANDROID = "{http://schemas.android.com/apk/res/android}"
PLACEMENTS = ("crystals", "crate", "wheel", "challenge", "daily_double", "weekly_bonus")


def fail(message):
    if os.environ.get("GITHUB_ACTIONS") == "true":
        print(f"::error title=AdMob configuration::{message}")
    raise SystemExit(message)


def configured_units():
    variables = {placement: "GALAXY_ADMOB_REWARDED_" + placement.upper() for placement in PLACEMENTS}
    units = {placement: os.environ.get(variable, "") for placement, variable in variables.items()}
    missing = [variables[placement] for placement, unit in units.items() if not unit]
    if missing:
        fail("Missing production rewarded variables: " + ", ".join(missing))
    malformed = [variables[placement] for placement, unit in units.items()
                 if not re.fullmatch(r"ca-app-pub-[0-9]+/[0-9]+", unit)]
    if malformed:
        fail("Invalid rewarded unit format in: " + ", ".join(malformed))
    if len(set(units.values())) != len(units):
        fail("Use a distinct rewarded ad unit for each new placement.")
    return units


def main():
    units = configured_units()
    if sys.argv[1] == "--check-config":
        print("All six rewarded variables are present, formatted and distinct.")
        return

    manifest = ET.parse(sys.argv[1]).getroot()
    if manifest.get("package") != "com.galaxystrike.spacesurvivor":
        fail("Incorrect Android package for AdMob.")
    metadata = {
        item.get(ANDROID + "name"): item.get(ANDROID + "value")
        for item in manifest.findall("application/meta-data")
    }
    for placement, expected in units.items():
        if metadata.get("com.galaxystrike.rewarded_" + placement) != expected:
            fail(f"Incorrect Android manifest value for GALAXY_ADMOB_REWARDED_{placement.upper()}.")
    for flag in ("license_checkout", "draft_catalog"):
        if metadata.get("com.galaxystrike." + flag) != "disabled":
            fail(f"Checkout flag is not disabled: {flag}.")
    print("Verified all six rewarded placements and disabled checkout.")


if __name__ == "__main__":
    main()
