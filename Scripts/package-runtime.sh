#!/bin/bash

set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: $0 <runtime folder> <output folder>" >&2
  exit 64
fi

runtime="$(cd "$1" && pwd)"
name="$(/usr/bin/basename "$runtime")"
output="$2"

if [[ ! -x "$runtime/bin/wine" ]]; then
  echo "$runtime has no bin/wine" >&2
  exit 65
fi

/bin/mkdir -p "$output"
archive="$(cd "$output" && pwd)/$name.tar.xz"
COPYFILE_DISABLE=1 /usr/bin/tar -C "$(/usr/bin/dirname "$runtime")" --exclude ".DS_Store" -cJf "$archive" "$name"

sha256="$(/usr/bin/shasum -a 256 "$archive" | /usr/bin/cut -d " " -f 1)"
version="$("$runtime/bin/wine" --version)"
bytes="$(/usr/bin/stat -f %z "$archive")"

/bin/cat <<JSON
{
  "name": "$name",
  "wineVersion": "${version#wine-}",
  "sha256": "$sha256",
  "bytes": $bytes
}
JSON
