fail() {
  echo "$1" >&2
  exit 64
}

download_verified() {
  local url="$1" algorithm="$2" expected="$3" directory="$4"
  local file actual
  file="$directory/$(/usr/bin/basename "$url")"
  [ -f "$file" ] || /usr/bin/curl -fsSL -o "$file" "$url"
  actual="$(/usr/bin/shasum -a "$algorithm" "$file" | /usr/bin/awk '{print $1}')"
  [ "$actual" = "$expected" ] || fail "Checksum mismatch for $file"
  echo "$file"
}
