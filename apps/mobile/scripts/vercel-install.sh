#!/usr/bin/env bash
# Vercel's installCommand (see ../vercel.json): installs the Flutter SDK, then the Dart packages.
# Runs from apps/mobile, the Vercel project's root directory.
set -euo pipefail

# The same exact pin CI reads. `environment.flutter` is the only `flutter:` line in pubspec.yaml
# that is followed by a version number.
version=$(sed -nE 's/^  flutter: *([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' pubspec.yaml)
if [ -z "$version" ]; then
  echo "No exact environment.flutter version found in pubspec.yaml" >&2
  exit 1
fi

# Outside the repo, so the SDK is never mistaken for project files. buildCommand uses this path too.
sdk="$HOME/flutter"

echo "Installing Flutter $version"
rm -rf "$sdk"
git clone --quiet --depth 1 --branch "$version" https://github.com/flutter/flutter.git "$sdk"

# --enforce-lockfile: fail rather than silently use versions other than those in pubspec.lock.
"$sdk/bin/flutter" pub get --enforce-lockfile
