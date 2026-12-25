# Local shortcuts; CI runs the same scripts (docs/CI-SPEC.md). Simulator: scripts/simulator.sh creates
# "Quire Test iPhone" on first use; `make sim-delete` removes it.
SIM_ID ?= $(shell scripts/simulator.sh)
DESTINATION = platform=iOS Simulator,id=$(SIM_ID)
DERIVED_DATA ?= .build/DerivedData
XCODEBUILD = xcodebuild -project Quire.xcodeproj -scheme Quire -destination '$(DESTINATION)' \
	-derivedDataPath $(DERIVED_DATA) -skipPackagePluginValidation -skipMacroValidation

.PHONY: project build test unit-test ui-test package-test lint format sim-delete clean

project:      ## Regenerate Quire.xcodeproj from project.yml (commit the result)
	scripts/generate-project.sh

build:        ## Build the app and all test bundles for the Simulator
	$(XCODEBUILD) build-for-testing

test:         ## Every test in the Quire scheme (package, host-app and UI tests) on the Simulator
	$(XCODEBUILD) test

unit-test:    ## Package tests + host-app tests on the Simulator (no UI tests)
	$(XCODEBUILD) test -skip-testing:QuireUITests

ui-test:      ## XCUITest journeys only
	$(XCODEBUILD) test -only-testing:QuireUITests

package-test: ## QuireKit tests on macOS (fast, no Simulator)
	swift test --package-path Packages/QuireKit

lint:         ## SwiftLint (strict) + swift-format lint (strict)
	swiftlint --strict --quiet
	xcrun swift-format lint --strict --recursive --parallel Quire QuireTests QuireUITests Packages/QuireKit/Sources Packages/QuireKit/Tests Packages/QuireKit/Package.swift

format:       ## Apply swift-format in place
	xcrun swift-format format --in-place --recursive --parallel Quire QuireTests QuireUITests Packages/QuireKit/Sources Packages/QuireKit/Tests Packages/QuireKit/Package.swift

sim-delete:   ## Delete the test Simulator created by scripts/simulator.sh
	scripts/simulator.sh --delete

clean:
	rm -rf $(DERIVED_DATA) Packages/QuireKit/.build
