#!/bin/bash
# reset.sh <udid> <phone|pad|duo>: a fresh install of the app with the two seeded drawings, so no sticker or
# setting survives from an earlier run. Needs SHOTS_APP: the daytime Release build of the app (see README.md).
set -e
u=$1; dev=$2; B=com.alice.turcanu.ColorBuddySwift; HERE="$(cd "$(dirname "$0")" && pwd)"
[ -d "$SHOTS_APP" ] || { echo "set SHOTS_APP to the built Mo.app"; exit 1; }
xcrun simctl terminate $u $B 2>/dev/null || true
xcrun simctl uninstall $u $B 2>/dev/null || true
xcrun simctl install $u "$SHOTS_APP"
xcrun simctl privacy $u grant photos-add $B; xcrun simctl privacy $u grant photos $B
xcrun simctl launch $u $B >/dev/null; sleep 3; xcrun simctl terminate $u $B
D=$(xcrun simctl get_app_container $u $B data)
rm -rf "$D/Library/Application Support/Artworks"; mkdir -p "$D/Library/Application Support/Artworks"
cp "$HERE/seed/$dev/"* "$D/Library/Application Support/Artworks/"
# These two live in the simulator-wide preferences, which the app also reads: no first-run screens, no Santa Edition.
xcrun simctl spawn $u defaults write $B ColorBuddySwift.acceptedLegalVersion -string 1
xcrun simctl spawn $u defaults write $B ColorBuddySwift.santaEdition -bool false
