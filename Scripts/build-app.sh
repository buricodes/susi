#!/bin/bash

set -euo pipefail

readonly app_name="Susi"

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
app_package="$repo_root/App"
output="$repo_root/build/$app_name.app"

/usr/bin/swift build --configuration release --package-path "$app_package"
binary="$(/usr/bin/swift build --configuration release --package-path "$app_package" --show-bin-path)/$app_name"

/bin/rm -rf "$output"
/bin/mkdir -p "$output/Contents/MacOS"
/bin/cp "$binary" "$output/Contents/MacOS/$app_name"
/bin/cp "$app_package/Info.plist" "$output/Contents/Info.plist"
/usr/bin/codesign --force --sign - "$output"

echo "Built ${output#"$repo_root"/}"
