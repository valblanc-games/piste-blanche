#!/bin/bash
# Construit l'appli sans signature, la lance sur un iPhone simulé et prend deux captures.
set -eo pipefail
mkdir -p essai
xcodebuild -project PisteBlanche.xcodeproj -scheme PisteBlanche -configuration Debug \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath construit CODE_SIGNING_ALLOWED=NO build | tee essai/construction.log | tail -40
APP=$(find construit/Build/Products -name 'PisteBlanche.app' -maxdepth 3 | head -1)
ID=$(xcrun simctl list devices available | grep -E 'iPhone' | head -1 | grep -oE '[0-9A-F-]{36}')
xcrun simctl boot "$ID" || true
xcrun simctl bootstatus "$ID" -b
xcrun simctl install "$ID" "$APP"
xcrun simctl launch "$ID" ch.valblanc.pisteblanche
xcrun simctl list devices | grep "$ID" > essai/iphone.txt
for n in 1 2 3 4; do sleep 40; xcrun simctl io "$ID" screenshot "essai/capture-$n.png"; done
# l'appli tourne toujours ?
xcrun simctl spawn "$ID" launchctl list | grep pisteblanche | tee -a essai/iphone.txt
