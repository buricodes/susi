#!/bin/bash

set -euo pipefail

readonly repository="buricodes/susi"

stop() {
  echo "$1" >&2
  exit 1
}

if [[ $# -ne 2 || ! "$1" =~ ^(prepare|publish)$ || ! "$2" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Usage: $0 prepare|publish <version, such as 0.3.0>" >&2
  exit 64
fi

readonly step="$1"
readonly version="$2"
readonly tag="v$version"

cd "$(dirname "$0")/.."
readonly info="App/Info.plist"
readonly image="build/Susi.dmg"

release_notes() {
  /usr/bin/awk -v heading="## $version (" '
    index($0, heading) == 1 { inside = 1; next }
    /^## / { inside = 0 }
    inside { print }
  ' CHANGELOG.md
}

update_notes() {
  release_notes | /usr/bin/sed -n 's/^\* //p' | /usr/bin/sed -e 's/\. .*//' -e 's/\.$//'
}

sign_update() {
  swift run --quiet --package-path Packages/UpdateKit update-signer "$@"
}

info_value() {
  /usr/bin/plutil -extract "$1" raw -o - "$info"
}

check_repository() {
  [[ "$(git branch --show-current)" == "main" ]] || stop "Switch to main first."
  [[ -z "$(git status --porcelain)" ]] || stop "Commit or put away your changes first."
  git fetch --quiet origin main
}

prepare() {
  [[ "$(git rev-parse HEAD)" == "$(git rev-parse origin/main)" ]] || stop "main is not the same as on GitHub."
  release_notes | /usr/bin/grep -q '[^[:space:]]' || stop "CHANGELOG.md has no notes under \"## $version (date)\"."
  if gh release view "$tag" --repo "$repository" >/dev/null 2>&1; then
    stop "$tag already exists on GitHub."
  fi

  [[ "$(sign_update public-key)" == "$(info_value SusiUpdatePublicKey)" ]] \
    || stop "This Mac does not have the signing key that Susi expects."

  make build
  make test
  make lint

  local build
  build="$(($(info_value CFBundleVersion) + 1))"
  /usr/bin/plutil -replace CFBundleShortVersionString -string "$version" "$info"
  /usr/bin/plutil -replace CFBundleVersion -string "$build" "$info"
  make dmg

  local checksum
  checksum="$(/usr/bin/shasum -a 256 "$image" | /usr/bin/cut -d " " -f 1)"
  /usr/bin/sed -i '' -e "s/^readonly version=.*/readonly version=\"$version\"/" \
    -e "s/^readonly checksum=.*/readonly checksum=\"$checksum\"/" Scripts/install.sh

  local minimum
  minimum="$(info_value LSMinimumSystemVersion)"
  update_notes | sign_update sign "$PWD/$image" "$version" "${minimum%%.*}" "$PWD/build"

  git commit --quiet --message "Susi $version" -- "$info" Scripts/install.sh
  {
    release_notes
    /bin/cat docs/release-install-notes.md
  } | gh release create "$tag" "$image" build/update.json build/update.json.sig --repo "$repository" --draft --target main \
    --title "Susi $version alpha" --notes-file -
  echo "The draft is ready. Try it, then run: make publish VERSION=$version"
}

publish() {
  [[ "$(info_value CFBundleShortVersionString)" == "$version" ]] || stop "Run make release VERSION=$version first."
  [[ "$(gh release view "$tag" --repo "$repository" --json isDraft --jq .isDraft)" == "true" ]] \
    || stop "$tag is not a draft on GitHub."
  git merge-base --is-ancestor origin/main HEAD || stop "main on GitHub has newer changes. Prepare the release again."

  folder="$(/usr/bin/mktemp -d)"
  trap '/bin/rm -rf "$folder"' EXIT
  gh release download "$tag" --repo "$repository" --pattern Susi.dmg --dir "$folder"
  echo "$(/usr/bin/sed -n 's/^readonly checksum="\(.*\)"$/\1/p' Scripts/install.sh)  $folder/Susi.dmg" \
    | /usr/bin/shasum -a 256 --check --status || stop "The file in the draft is not the one that was prepared."

  git push --quiet origin main
  gh release edit "$tag" --repo "$repository" --draft=false --latest
  echo "Susi $version is public."
}

check_repository
"$step"
