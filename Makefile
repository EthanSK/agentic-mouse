# Build, test and package Agentic Mouse without installing it; run make help for targets. — GPT-6.1 Sol
.DEFAULT_GOAL := help
SHELL := /bin/bash

.PHONY: help build release test test-extension test-vscode-bridge vscode-bridge test-karabiner test-install test-packaging test-verbose clean app install-candidate doctor keymap mapping simulate karabiner check site test-site

SWIFT_JOBS ?= 2
CODE_SIGN_IDENTITY ?=
REQUIRE_ICUE_SDK ?= 1

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-14s\033[0m %s\n", $$1, $$2}'

build: ## Debug build
	swift build --jobs $(SWIFT_JOBS) --scratch-path .build.noindex

release: ## Release build
	swift build --jobs $(SWIFT_JOBS) --scratch-path .build.noindex -c release

test: ## Run the hardware-free test suite
	swift test --jobs $(SWIFT_JOBS) --scratch-path .build.noindex

test-extension: ## Test the fail-closed Musixmatch Chrome extension
	node --test extensions/musixmatch-playback/tests/*.test.mjs

test-vscode-bridge: ## Test and package-check the direct VS Code command bridge
	node --test Integrations/VSCode/test/*.test.js
	bash Scripts/package-vscode-bridge.sh .build.noindex/agentic-mouse-vscode-bridge-test.vsix

vscode-bridge: ## Package the local VS Code command bridge VSIX
	bash Scripts/package-vscode-bridge.sh

test-packaging: ## Test monotonic marketing/build versions for signed candidates
	bash Tests/PackagingTests/test-app-version.sh
	bash Tests/PackagingTests/test-runtime-supervisor.sh

test-install: ## Test first installation and updates against temporary Karabiner profiles
	python3 -m unittest discover -s Tests/InstallationTests -p 'test_*.py'

karabiner: ## Generate the Karabiner adapter and action catalog
	python3 Scripts/generate-karabiner.py

test-karabiner: ## Validate semantic action sources and generated Karabiner JSON
	python3 Scripts/generate-karabiner.py --check
	python3 -m unittest discover -s Tests/KarabinerGeneratorTests -p 'test_*.py'
	@karabiner_cli="/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli"; \
	if [ ! -x "$$karabiner_cli" ]; then \
		karabiner_cli="/Library/Application Support/org.pqrs/Karabiner-Elements/bin/karabiner_cli"; \
	fi; \
	if [ -x "$$karabiner_cli" ]; then \
		"$$karabiner_cli" --lint-complex-modifications Karabiner/generated/agentic-mouse.json && \
		"$$karabiner_cli" --lint-complex-modifications Karabiner/generated/agentic-mouse-runtime.json; \
	else \
		echo "Karabiner CLI not installed; structural generator tests passed"; \
	fi

test-verbose: ## Run tests with full output
	swift test --jobs $(SWIFT_JOBS) --scratch-path .build.noindex --verbose

check: clean build test test-extension test-vscode-bridge test-karabiner test-install test-packaging test-site ## Clean build followed by the full test suite
	bash -n Scripts/package-app.sh
	bash -n Scripts/package-vscode-bridge.sh
	bash -n Scripts/update-app-version.sh
	@echo "clean build + tests passed"

site: ## Build the interactive website from native mode definitions
	python3 Scripts/build-site.py

test-site: site ## Verify the generated mode graph and browser simulation
	node --test Tests/ShowcaseTests/*.test.mjs

clean: ## Remove build products
	swift package --scratch-path .build.noindex clean
	rm -rf .build.noindex build.noindex .build build

app: ## Package AgenticMouse.app into ./build.noindex (installs nothing)
	bash ./Scripts/package-app.sh

install-candidate: ## Package a stable Developer-ID app for guarded installation
	INSTALL_CANDIDATE=1 CODE_SIGN_IDENTITY="$(CODE_SIGN_IDENTITY)" REQUIRE_ICUE_SDK="$(REQUIRE_ICUE_SDK)" bash ./Scripts/package-app.sh

doctor: build ## Show the resolved configuration, redacted
	swift run --scratch-path .build.noindex agentic-mouse-doctor config

keymap: build ## Print the multi-tap keymap
	swift run --scratch-path .build.noindex agentic-mouse-doctor keymap

mapping: build ## Print the normal / VS Code iCUE assignments this helper assumes
	swift run --scratch-path .build.noindex agentic-mouse-doctor mapping

simulate: build ## Drive the whole coordinator against fakes, no hardware needed
	swift run --scratch-path .build.noindex agentic-mouse-doctor simulate
