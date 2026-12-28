SHELL := /bin/bash
.SHELLFLAGS := -euo pipefail -c

PACKAGES := $(patsubst %/Package.swift,%,$(wildcard Packages/*/Package.swift))
SWIFT_DIRECTORIES := $(wildcard Packages App)

.PHONY: bootstrap build test lint format app dmg release publish run fixtures spike-wine compatibility real-tests clean

bootstrap:
	xcode-select -p >/dev/null || { echo "Install Xcode first."; exit 1; }
	swift format --version >/dev/null
	command -v swiftlint >/dev/null || brew install swiftlint

build:
	for package in $(PACKAGES); do swift build --package-path "$$package" || exit 1; done
	swift build --package-path App

test:
	for package in $(PACKAGES); do swift test --package-path "$$package" || exit 1; done

real-tests:
	Scripts/real-tests.sh

compatibility:
	SUSI_UPDATE_DOCS=1 swift test --package-path Packages/ProfileKit --filter CompatibilityMatrixTests

lint:
	swift format lint --strict --recursive --parallel $(SWIFT_DIRECTORIES)
	swiftlint lint --strict --quiet

format:
	swift format format --in-place --recursive --parallel $(SWIFT_DIRECTORIES)

app:
	Scripts/build-app.sh

dmg:
	Scripts/package-app.sh

release:
	Scripts/release.sh prepare "$(VERSION)"

publish:
	Scripts/release.sh publish "$(VERSION)"

run: app
	open build/Susi.app

fixtures:
	Scripts/build-fixtures.sh

spike-wine:
	test -n "$(WINE)" -a -n "$(LABEL)" || { echo "Usage: make spike-wine WINE=<path to wine> LABEL=<route label>"; exit 64; }
	Spikes/runtime-evaluation/run-fixtures.sh "$(WINE)" "$(LABEL)"

clean:
	for package in $(PACKAGES); do rm -rf "$$package/.build"; done
	rm -rf App/.build build
	rm -rf TestFixtures/WindowsPrograms/build
