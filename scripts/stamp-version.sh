#!/bin/sh
# Runs at the end of every app build: writes the version, date and commit into the built app.
set -eu
plist="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"
cd "${SRCROOT}"
version=$(tr -d '[:space:]' < VERSION)
commit=$(git rev-parse --short HEAD 2>/dev/null || echo unknown)
count=$(git rev-list --count HEAD 2>/dev/null || echo 1)
[ -z "$(git status --porcelain -- App Packages Config VERSION 2>/dev/null)" ] || commit="${commit}, changed"
put() {
    /usr/libexec/PlistBuddy -c "Set :$1 $2" "$plist" 2>/dev/null || /usr/libexec/PlistBuddy -c "Add :$1 string $2" "$plist"
}
put CFBundleShortVersionString "$version"
put CFBundleVersion "$count"
put PSBuildDate "$(date +%Y-%m-%d)"
put PSCommit "$commit"
