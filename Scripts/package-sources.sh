#!/bin/bash

set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "Usage: $0 <runtime name> <folder of source archives> <output folder>" >&2
  exit 64
fi

readonly name="$1"
repo_root="$(cd "$(dirname "$0")/.." && pwd)"
archives="$(cd "$2" && pwd)"
/bin/mkdir -p "$3"
output="$(cd "$3" && pwd)/$name-sources.tar"

staging="$(/usr/bin/mktemp -d)"
trap '/bin/rm -rf "$staging"' EXIT
root="$staging/$name-sources"
/bin/mkdir -p "$root/archives" "$root/Spikes"

/bin/cp "$archives"/* "$root/archives/"
/bin/cp -R "$repo_root/Spikes/wine-build" "$repo_root/Spikes/lib" "$root/Spikes/"
/bin/rm -rf "$root/Spikes/wine-build/output"
(cd "$root/archives" && /usr/bin/shasum -a 256 ./*) >"$root/SHA256SUMS"

COPYFILE_DISABLE=1 /usr/bin/tar -C "$staging" --exclude ".DS_Store" -cf "$output" "$name-sources"
/usr/bin/shasum -a 256 "$output"
