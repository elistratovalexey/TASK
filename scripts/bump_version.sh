#!/usr/bin/env bash
set -euo pipefail
V="${1:?usage: bump_version.sh 1.5.0}"
cd "$(dirname "$0")/.."
sed -i "s/^version: .*/version: ${V}+1/" pubspec.yaml
sed -i "s/msix_version: .*/msix_version: ${V}.0/" pubspec.yaml
sed -i "s/const appVersion = '.*'/const appVersion = '${V}'/" lib/version.dart
git add pubspec.yaml lib/version.dart
git commit -m "release v${V}"
git tag "v${V}"
git push origin main
git push origin "v${V}"
echo "tag v${V} pushed -> Release workflow builds & publishes all installers"
