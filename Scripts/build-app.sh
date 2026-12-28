#!/bin/bash

set -euo pipefail

readonly app_name="Susi"

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
app_package="$repo_root/App"
output="$repo_root/build/$app_name.app"

/usr/bin/swift build --configuration release --package-path "$app_package"
binary="$(/usr/bin/swift build --configuration release --package-path "$app_package" --show-bin-path)/$app_name"

/bin/rm -rf "$output"
/bin/mkdir -p "$output/Contents/MacOS" "$output/Contents/Resources"
/bin/cp "$binary" "$output/Contents/MacOS/$app_name"
/bin/cp "$app_package/Info.plist" "$output/Contents/Info.plist"
/bin/cp -R "$repo_root/Profiles" "$output/Contents/Resources/Profiles"
/bin/rm -f "$output/Contents/Resources/Profiles/README.md"
/bin/cp -R "$repo_root/test-records" "$output/Contents/Resources/test-records"
/bin/mkdir -p "$output/Contents/Resources/Runtimes"
/bin/cp "$repo_root/Runtimes/runtimes.json" "$output/Contents/Resources/Runtimes/runtimes.json"
/bin/cp "$repo_root/LICENSE" "$repo_root/THIRD_PARTY.md" "$output/Contents/Resources/"
/usr/bin/find "$output" -name .DS_Store -delete
/usr/bin/swift "$repo_root/Scripts/make-app-icon.swift" "$app_package/Resources/logo.png" \
  "$output/Contents/Resources/AppIcon.icns"
/usr/bin/codesign --force --sign - "$output"

echo "Built ${output#"$repo_root"/}"
