#!/usr/bin/env bash
set -euo pipefail

build_log=$(mktemp)
trap 'rm -f -- "$build_log"' EXIT

status=0
flutter build apk "$@" 2>&1 | tee "$build_log" || status=$?
if (( status == 0 )); then
  exit 0
fi

if ! grep -Eq 'https://(repo\.maven\.apache\.org|repo1\.maven\.org)/maven2/.*status code 429([^0-9]|$)' "$build_log"; then
  exit "$status"
fi

echo '::warning::Maven Central returned HTTP 429. Retrying the Android APK build in 60 seconds.'
sleep 60
flutter build apk "$@"
