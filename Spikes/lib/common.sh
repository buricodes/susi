readonly timed_out_status=124

fail() {
  echo "$1" >&2
  exit 64
}

require_label() {
  [[ "$1" =~ ^[A-Za-z0-9._-]+$ ]] || fail "The label may only contain letters, digits, dots, dashes and underscores."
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

use_wine() {
  [ -f "$1" ] && [ -x "$1" ] || fail "Not an executable file: $1"
  local wine_dir
  wine_dir="$(cd "$(/usr/bin/dirname "$1")" && pwd)"
  wine="$wine_dir/$(/usr/bin/basename "$1")"
  wineserver="$wine_dir/wineserver"
  [ -x "$wineserver" ] || fail "wineserver was not found next to $wine"
  wine_version="$("$wine" --version 2>&1 | /usr/bin/head -n 1)" ||
    fail "macOS stopped Wine before it could run, usually because Gatekeeper has not approved it. See \"Approving Wine in macOS\" in Spikes/runtime-evaluation/README.md."
}

stop_wine() {
  "$wineserver" -k >/dev/null 2>&1 || true
}

run_with_timeout() {
  local seconds="$1" stdout_file="$2" stderr_file="$3"
  shift 3
  "$@" >"$stdout_file" 2>"$stderr_file" &
  local pid=$!
  local waited=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$waited" -ge "$seconds" ]; then
      /usr/bin/pkill -TERM -P "$pid" 2>/dev/null || true
      kill "$pid" 2>/dev/null || true
      { wait "$pid"; } 2>/dev/null || true
      stop_wine
      return "$timed_out_status"
    fi
    /bin/sleep 1
    waited=$((waited + 1))
  done
  { wait "$pid"; } 2>/dev/null
}
