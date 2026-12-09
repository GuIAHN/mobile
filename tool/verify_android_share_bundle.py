"""Check the signed AAB itself, not the Dart lockfile or generated sources."""

import argparse
import re
import sys
from zipfile import BadZipFile, ZipFile


def check_bundle(path):
    with ZipFile(path) as bundle:
        dex_names = [name for name in bundle.namelist()
                     if re.fullmatch(r"base/dex/classes(?:\d+)?\.dex", name)]
        if not any(b"dev.fluttercommunity.plus/share\0" in bundle.read(name)
                   for name in dex_names):
            raise ValueError("share_plus method channel missing from Android DEX")
        manifest = bundle.read("base/manifest/AndroidManifest.xml")
        if b".flutter.share_provider" not in manifest:
            raise ValueError("share_plus provider missing from Android manifest")
        if b"EXTRA_CHOSEN_COMPONENT" not in manifest:
            raise ValueError("share_plus chooser receiver missing from Android manifest")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("aab")
    args = parser.parse_args()
    try:
        check_bundle(args.aab)
    except (OSError, BadZipFile, KeyError, ValueError) as error:
        sys.exit(f"Invalid Android share integration: {error}")
    print("OK: Android share_plus channel, provider and chooser receiver present in release AAB.")
