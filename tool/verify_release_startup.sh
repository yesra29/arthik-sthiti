#!/bin/sh
# Release-only check: R8 must not strip what WorkManager creates reflectively
# at start-up. Run after `flutter build apk --release --flavor <store|full>`.
# Fails if the shrinker removed WorkDatabase_Impl's no-argument constructor,
# which crashes the app before Flutter starts (NoSuchMethodException).
set -eu
cd "$(dirname "$0")/.."
status=0
for flavour in store full; do
  usage="build/app/outputs/mapping/${flavour}Release/usage.txt"
  [ -f "$usage" ] || { echo "skip $flavour: no $usage (not built)"; continue; }
  if sed -n '/^androidx\.work\.impl\.WorkDatabase_Impl:/,/^[a-z]/p' "$usage" |
      grep -q 'void <init>()'; then
    echo "FAIL $flavour: R8 removed WorkDatabase_Impl.<init>()"
    status=1
  else
    echo "ok   $flavour: WorkDatabase_Impl.<init>() kept"
  fi
done
exit $status
