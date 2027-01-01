#!/bin/bash
# Construit l'appli sans signature, la lance sur un iPhone simulé et prend des captures.
set -o pipefail
mkdir -p essai
J=essai/journal.txt; : > "$J"
note() { echo "$(date +%H:%M:%S) $*" | tee -a "$J"; }
# lim <secondes> commande : une commande bloquée ne bloque pas tout l'essai
lim() { perl -e 'alarm shift @ARGV; exec @ARGV or exit 127' "$@"; }

note "construction avec $(xcodebuild -version | tr '\n' ' ')"
xcodebuild -project PisteBlanche.xcodeproj -scheme PisteBlanche -configuration Debug \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath construit CODE_SIGNING_ALLOWED=NO build > essai/construction.log 2>&1
R=$?
tail -5 essai/construction.log
grep -E "error:|warning:" essai/construction.log | sort -u | tee -a "$J"
note "construction terminée, code $R"
[ $R -eq 0 ] || exit $R

APP=$(find construit/Build/Products -name 'PisteBlanche.app' -maxdepth 3 | head -1)
L=$(xcrun simctl list devices available | grep -E 'iPhone' | head -1)
ID=$(echo "$L" | grep -oE '[0-9A-F-]{36}')
note "iPhone simulé : $L"
lim 60 xcrun simctl boot "$ID" 2>&1 | tee -a "$J"
lim 420 xcrun simctl bootstatus "$ID" -b > /dev/null 2>&1; note "démarré"
lim 120 xcrun simctl install "$ID" "$APP" 2>&1 | tee -a "$J"; note "installée"
lim 120 xcrun simctl launch "$ID" ch.valblanc.pisteblanche 2>&1 | tee -a "$J"; L=${PIPESTATUS[0]}; note "lancée, code $L"
for n in 1 2 3 4; do
  sleep 35
  lim 60 xcrun simctl io "$ID" screenshot "essai/capture-$n.png" > /dev/null 2>&1; note "capture $n, code $?"
done
lim 30 xcrun simctl spawn "$ID" launchctl list 2>/dev/null | grep pisteblanche | tee -a "$J"
ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i piste | tee -a "$J"
note "fin"
exit $L
