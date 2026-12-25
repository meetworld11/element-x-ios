#!/bin/bash
# Build phase of the app (Select/project.yml), before code signing: the built app keeps only the languages Select is
# translated to, and Select's own permission texts and privacy manifest replace Element's.
# The upstream files can't be left out of the target instead: XcodeGen only appends to its sources.
set -euo pipefail

SUPPORTING_FILES="$SRCROOT/Select/SupportingFiles/ElementX"
APP="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH"

for bundle in "$APP" "$APP/Settings.bundle"; do
    find "$bundle" -maxdepth 1 -name '*.lproj' ! -name en.lproj ! -name ru.lproj -exec rm -rf {} +
done

for language in en ru; do
    # Binary, as Xcode converts the strings files it copies.
    plutil -convert binary1 -o "$APP/$language.lproj/InfoPlist.strings" "$SUPPORTING_FILES/$language.lproj/InfoPlist.strings"
done
cp "$SUPPORTING_FILES/PrivacyInfo.xcprivacy" "$APP/PrivacyInfo.xcprivacy"

# iOS reads the permission texts from these files, so another app's name here is what the user sees.
if plutil -convert xml1 -o - "$APP/Info.plist" "$APP"/*.lproj/InfoPlist.strings | grep 'Element X'; then
    echo "error: the permission texts of the built app mention Element X"
    exit 1
fi
