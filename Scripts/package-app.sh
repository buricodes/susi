#!/bin/bash

set -euo pipefail

readonly app_name="Susi"

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
app="$repo_root/build/$app_name.app"
image="$repo_root/build/$app_name.dmg"

"$repo_root/Scripts/build-app.sh"
staging="$(/usr/bin/mktemp -d)"
trap '/bin/rm -rf "$staging"' EXIT
/bin/cp -R "$app" "$staging/"
/bin/ln -s /Applications "$staging/Applications"
/usr/bin/hdiutil create -quiet -ov -volname "$app_name" -srcfolder "$staging" -format UDZO "$image"
/usr/bin/shasum -a 256 "$image"
