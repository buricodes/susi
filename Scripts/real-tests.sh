#!/bin/bash

set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"

set_if_present() {
  local name="$1" path="$2"
  if [[ -z "${!name:-}" && -e "$path" ]]; then
    export "$name=$path"
  fi
  echo "$name=${!name:-not set, tests needing it are skipped}"
}

set_if_present RUNTIMEKIT_WINE "$HOME/Wine/wine-11.0-dxmt-exports"
set_if_present LIBRARYFEATURE_CROSSOVER_WINE "$HOME/Wine/wine-cx26.3-r2"
set_if_present LAUNCHKIT_PROGRAM_ARGUMENTS_WINE "$HOME/Wine/wine-cx26.3-r5"
set_if_present RUNTIMEKIT_GPTK_DMG "$HOME/Downloads/Evaluation_environment_for_Windows_games_3.0.dmg"
echo "LIBRARYFEATURE_RUNTIME_ARCHIVE=${LIBRARYFEATURE_RUNTIME_ARCHIVE:-not set, the runtime install test is skipped}"
echo "LAUNCHKIT_STEAM_PREFIX=${LAUNCHKIT_STEAM_PREFIX:-not set, the Steam tests are skipped}"

run() {
  local package="$1" filter="$2"
  echo "== $package: $filter"
  /usr/bin/swift test --package-path "$repo_root/Packages/$package" --filter "$filter"
}

run PrefixKit RealPrefixTests
run LaunchKit "RealLaunchTests|RealInstallTests|RealFreezeTests|RealSteamTests|RealProgramArgumentsTests|RealWindowsToolTests|PEIconTests"
run LibraryFeature "RealHandOverTests|RealBackupTests|RealRepairTests|RealRuntimeChoiceTests|RealD3DMetalTests|RealRuntimeInstallTests"
