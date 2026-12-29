#!/usr/bin/env bash
#
# Builds AgenticMouse.app into ./build.noindex/.
#
# Deterministic and self-contained: given the same source tree it produces the
# same bundle layout every time. It does not install anything, does not touch
# ~/Library, does not register its bundled login item, and does not modify any
# system setting. Copying the result out of ./build.noindex/ is a separate decision.
#
# The proprietary iCUE SDK is never vendored into this repository. If it is
# available at package time it is copied into the bundle so the app can find it
# without any environment setup; if it is not, the app still builds and simply
# reports lighting as unavailable until the SDK is installed somewhere on its
# search path.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="${AGENTIC_MOUSE_BUILD_DIR:-${REPO_ROOT}/build.noindex}"
SWIFT_SCRATCH_PATH="${AGENTIC_MOUSE_SWIFT_SCRATCH_PATH:-${REPO_ROOT}/.build.noindex}"
APP_NAME="AgenticMouse"
APP_DIR="${BUILD_DIR}/${APP_NAME}.app"
SUPERVISOR_APP_DIR="${APP_DIR}/Contents/Library/LoginItems/AgenticMouseSupervisor.app"
CONFIGURATION="${CONFIGURATION:-release}"
CODE_SIGN_IDENTITY="${CODE_SIGN_IDENTITY:--}"
INSTALL_CANDIDATE="${INSTALL_CANDIDATE:-0}"
DISTRIBUTION_BUILD="${DISTRIBUTION_BUILD:-0}"
PUBLIC_UNSIGNED_BUILD="${PUBLIC_UNSIGNED_BUILD:-0}"
REQUIRE_ICUE_SDK="${REQUIRE_ICUE_SDK:-1}"
INFO_PLIST="${REPO_ROOT}/Resources/Info.plist"
CURRENT_MARKETING_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${INFO_PLIST}")"
CURRENT_BUILD_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "${INFO_PLIST}")"
REQUESTED_RELEASE_VERSION="${RELEASE_VERSION:-}"

if [[ ! "${CURRENT_MARKETING_VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] \
  || [[ ! "${CURRENT_BUILD_VERSION}" =~ ^[1-9][0-9]*$ ]]; then
  printf '\033[31m error:\033[0m invalid app version metadata in %s.\n' "${INFO_PLIST}" >&2
  exit 65
fi

version_is_greater() {
  local candidate="$1"
  local current="$2"
  local candidate_major candidate_minor candidate_patch
  local current_major current_minor current_patch
  IFS=. read -r candidate_major candidate_minor candidate_patch <<< "${candidate}"
  IFS=. read -r current_major current_minor current_patch <<< "${current}"
  local candidate_parts=("${candidate_major}" "${candidate_minor}" "${candidate_patch}")
  local current_parts=("${current_major}" "${current_minor}" "${current_patch}")
  local index
  for index in 0 1 2; do
    if (( 10#${candidate_parts[$index]} > 10#${current_parts[$index]} )); then
      return 0
    fi
    if (( 10#${candidate_parts[$index]} < 10#${current_parts[$index]} )); then
      return 1
    fi
  done
  return 1
}

IFS=. read -r CURRENT_MAJOR CURRENT_MINOR CURRENT_PATCH <<< "${CURRENT_MARKETING_VERSION}"
DEFAULT_NEXT_MARKETING_VERSION="${CURRENT_MAJOR}.${CURRENT_MINOR}.$((10#${CURRENT_PATCH} + 1))"
NEXT_INSTALL_MARKETING_VERSION="${REQUESTED_RELEASE_VERSION:-${DEFAULT_NEXT_MARKETING_VERSION}}"

if [[ ! "${NEXT_INSTALL_MARKETING_VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  printf '\033[31m error:\033[0m release version must use numeric major.minor.patch.\n' >&2
  exit 65
fi
if ! version_is_greater "${NEXT_INSTALL_MARKETING_VERSION}" "${CURRENT_MARKETING_VERSION}"; then
  printf '\033[31m error:\033[0m the next install version %s must be greater than the recorded version %s.\n' \
    "${NEXT_INSTALL_MARKETING_VERSION}" "${CURRENT_MARKETING_VERSION}" >&2
  exit 65
fi

PACKAGE_MARKETING_VERSION="${CURRENT_MARKETING_VERSION}"
PACKAGE_BUILD_VERSION="${CURRENT_BUILD_VERSION}"
if [[ "${INSTALL_CANDIDATE}" == "1" ]]; then
  PACKAGE_MARKETING_VERSION="${NEXT_INSTALL_MARKETING_VERSION}"
  PACKAGE_BUILD_VERSION="$((CURRENT_BUILD_VERSION + 1))"
fi
PACKAGE_VERSION_LABEL="v${PACKAGE_MARKETING_VERSION} (${PACKAGE_BUILD_VERSION})"

case "${1:-}" in
  --print-version)
    printf 'v%s (%s)\n' "${CURRENT_MARKETING_VERSION}" "${CURRENT_BUILD_VERSION}"
    exit 0
    ;;
  --print-next-install-version)
    printf 'v%s (%s)\n' "${NEXT_INSTALL_MARKETING_VERSION}" "$((CURRENT_BUILD_VERSION + 1))"
    exit 0
    ;;
  "") ;;
  *)
    printf 'usage: %s [--print-version|--print-next-install-version]\n' "$0" >&2
    exit 64
    ;;
esac

if [[ "${INSTALL_CANDIDATE}" == "1" && "${CODE_SIGN_IDENTITY}" == "-" ]]; then
  printf '\033[31m error:\033[0m INSTALL_CANDIDATE=1 requires a stable Developer ID identity; refusing an ad-hoc bundle that would invalidate Accessibility trust.\n' >&2
  exit 1
fi

if [[ "${REQUIRE_ICUE_SDK}" != "0" && "${REQUIRE_ICUE_SDK}" != "1" ]]; then
  printf 'error: REQUIRE_ICUE_SDK must be 0 or 1.\n' >&2
  exit 64
fi
if [[ "${CODE_SIGN_IDENTITY}" != "-" ]]; then
  if ! security find-identity -v -p codesigning | grep -Fq "\"${CODE_SIGN_IDENTITY}\""; then # A new user's Mac lacks Ethan's certificate; fail before building or replacing a candidate.
    printf 'error: signing identity is unavailable: %s\nList your identities with: security find-identity -v -p codesigning\n' "${CODE_SIGN_IDENTITY}" >&2
    exit 1
  fi
fi

# Where to look for the SDK to embed. Override with ICUE_SDK_FRAMEWORK.
ICUE_SDK_FRAMEWORK="${ICUE_SDK_FRAMEWORK:-/Volumes/iCUESDK/iCUESDK.framework}"
if [[ "${CODE_SIGN_IDENTITY}" != "-" && "${REQUIRE_ICUE_SDK}" == "1" && ! -d "${ICUE_SDK_FRAMEWORK}" ]]; then # Missing Corsair lighting must block the normal signed install before it overwrites a previous candidate.
  printf 'error: set ICUE_SDK_FRAMEWORK to the audited framework. Use REQUIRE_ICUE_SDK=0 only for a build without Corsair lighting.\n' >&2
  exit 1
fi

log() { printf '\033[1m==>\033[0m %s\n' "$1"; }
warn() { printf '\033[33m warning:\033[0m %s\n' "$1" >&2; }

PROVENANCE_FILE=""
if [[ "${INSTALL_CANDIDATE}" == "1" ]]; then
  PROVENANCE_FILE="$(mktemp /tmp/agentic-mouse-provenance.XXXXXX)"
  trap 'rm -f -- "${PROVENANCE_FILE}"' EXIT
  python3 "${REPO_ROOT}/Scripts/install-provenance.py" prepare \
    --repo "${REPO_ROOT}" --manifest "${PROVENANCE_FILE}" \
    --marketing "${PACKAGE_MARKETING_VERSION}" --build "${PACKAGE_BUILD_VERSION}"
fi

BUILD_FLAGS=()
SIGN_FLAGS=()
APP_SIGN_FLAGS=()
if [[ "${DISTRIBUTION_BUILD}" == "1" ]]; then
  if [[ "${INSTALL_CANDIDATE}" != "0" || ( "${CODE_SIGN_IDENTITY}" != "Developer ID Application: "* && "${PUBLIC_UNSIGNED_BUILD}" != "1" ) ]]; then
    printf 'error: distribution requires Developer ID and an already recorded version.\n' >&2
    exit 65
  fi
  BUILD_FLAGS=(--arch arm64 --arch x86_64)
  SIGN_FLAGS=(--options runtime --timestamp)
  APP_SIGN_FLAGS=(--entitlements "${REPO_ROOT}/Resources/Distribution.entitlements")
elif [[ "${INSTALL_CANDIDATE}" == "1" && "${CODE_SIGN_IDENTITY}" == "Developer ID Application: "* ]]; then
  # Local attended replacements need the stable identity, not a distribution
  # timestamp. Keep notarized distribution builds on the timestamped path above.
  SIGN_FLAGS=(--timestamp=none)
fi
log "Building (${CONFIGURATION})"
swift build --jobs 2 --package-path "${REPO_ROOT}" --scratch-path "${SWIFT_SCRATCH_PATH}" -c "${CONFIGURATION}" ${BUILD_FLAGS[@]+"${BUILD_FLAGS[@]}"}
BIN_PATH="$(swift build --jobs 2 --package-path "${REPO_ROOT}" --scratch-path "${SWIFT_SCRATCH_PATH}" -c "${CONFIGURATION}" ${BUILD_FLAGS[@]+"${BUILD_FLAGS[@]}"} --show-bin-path)"

log "Assembling ${APP_NAME}.app ${PACKAGE_VERSION_LABEL}"
if [[ -n "${PROVENANCE_FILE}" ]]; then
  python3 "${REPO_ROOT}/Scripts/install-provenance.py" check-source --manifest "${PROVENANCE_FILE}"
fi
rm -rf "${APP_DIR}"
mkdir -p "${APP_DIR}/Contents/MacOS"
mkdir -p "${APP_DIR}/Contents/Resources"
mkdir -p "${APP_DIR}/Contents/Frameworks"
mkdir -p "${SUPERVISOR_APP_DIR}/Contents/MacOS"

cp "${BIN_PATH}/agentic-mouse" "${APP_DIR}/Contents/MacOS/${APP_NAME}"
cp "${BIN_PATH}/agentic-mouse-doctor" "${APP_DIR}/Contents/MacOS/agentic-mouse-doctor"
cp "${BIN_PATH}/agentic-mouse-supervisor" \
  "${SUPERVISOR_APP_DIR}/Contents/MacOS/AgenticMouseSupervisor"
cp "${INFO_PLIST}" "${APP_DIR}/Contents/Info.plist"
# Derive distributed legal notices from their canonical source files. — GPT-6.1 Sol
cp "${REPO_ROOT}/LICENSE" "${APP_DIR}/Contents/Resources/LICENSE"
cp "${REPO_ROOT}/LICENSING.md" "${APP_DIR}/Contents/Resources/LICENSING.md"
ditto "${REPO_ROOT}/LICENSES" "${APP_DIR}/Contents/Resources/LICENSES"
# Sparkle distributes its notices beside the framework. Copy them from the exact SwiftPM artifact we link. — GPT-6.3 Astra
SPARKLE_NOTICE="${SWIFT_SCRATCH_PATH}/artifacts/sparkle/Sparkle/LICENSE"
test -s "${SPARKLE_NOTICE}"
cp "${SPARKLE_NOTICE}" "${APP_DIR}/Contents/Resources/LICENSES/Sparkle.txt"
cp "${REPO_ROOT}/Resources/AppIcon.icns" "${APP_DIR}/Contents/Resources/AppIcon.icns"
cp "${REPO_ROOT}/Resources/StatusIconTemplate.png" "${APP_DIR}/Contents/Resources/StatusIconTemplate.png"
cp "${REPO_ROOT}/Resources/Realivy.png" "${APP_DIR}/Contents/Resources/Realivy.png"
cp "${REPO_ROOT}/Resources/Hedera.jpg" "${APP_DIR}/Contents/Resources/Hedera.jpg"
ditto "${REPO_ROOT}/Resources/en.lproj" "${APP_DIR}/Contents/Resources/en.lproj"
cp "${REPO_ROOT}/docs/SETUP-GUIDE.md" "${APP_DIR}/Contents/Resources/SetupGuide.md"
cp "${REPO_ROOT}/docs/AGENT-SETUP.md" "${APP_DIR}/Contents/Resources/AgentSetupGuide.md"
cp "${REPO_ROOT}/docs/REPRODUCE.md" "${APP_DIR}/Contents/Resources/ReproduceGuide.md"
cp "${REPO_ROOT}/Karabiner/generated/agentic-mouse-runtime.json" \
  "${APP_DIR}/Contents/Resources/agentic-mouse-runtime.json"
if [[ -n "${PROVENANCE_FILE}" ]]; then
  cp "${PROVENANCE_FILE}" "${APP_DIR}/Contents/Resources/BuildProvenance.json"
fi
cp "${REPO_ROOT}/Resources/SupervisorInfo.plist" \
  "${SUPERVISOR_APP_DIR}/Contents/Info.plist"
bash "${REPO_ROOT}/Scripts/package-vscode-bridge.sh" \
  "${APP_DIR}/Contents/Resources/AgenticMouseVSCodeBridge.vsix"
bash "${REPO_ROOT}/Scripts/update-app-version.sh" \
  "${APP_DIR}/Contents/Info.plist" \
  "${PACKAGE_MARKETING_VERSION}" \
  "${PACKAGE_BUILD_VERSION}"
bash "${REPO_ROOT}/Scripts/update-app-version.sh" \
  "${SUPERVISOR_APP_DIR}/Contents/Info.plist" \
  "${PACKAGE_MARKETING_VERSION}" \
  "${PACKAGE_BUILD_VERSION}"
# Derive the in-app reference from the same inert native graph as the website,
# bound to this candidate's version, never a second editable button list. — GPT-6.1 Sol
(cd "${REPO_ROOT}" && "${BIN_PATH}/agentic-mouse-site" --info-plist "${APP_DIR}/Contents/Info.plist") > "${APP_DIR}/Contents/Resources/SetupMap.json"
# Local installs can precede the full test suite. Reject split actions in the
# actual packaged map before signing or advancing the version. — GPT-6.3 Astra
node "${REPO_ROOT}/Tests/ShowcaseTests/shared-controls.mjs" "${APP_DIR}/Contents/Resources/SetupMap.json"
SUPERVISOR_MARKETING_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${SUPERVISOR_APP_DIR}/Contents/Info.plist")"
SUPERVISOR_BUILD_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "${SUPERVISOR_APP_DIR}/Contents/Info.plist")"
if [[ "${SUPERVISOR_MARKETING_VERSION}" != "${PACKAGE_MARKETING_VERSION}" \
  || "${SUPERVISOR_BUILD_VERSION}" != "${PACKAGE_BUILD_VERSION}" ]]; then
  printf '\033[31m error:\033[0m runtime supervisor version does not match the outer app.\n' >&2
  exit 1
fi

# SwiftPM links Sparkle dynamically; preserve its versioned symlinks and sign
# every nested installer component with the containing app's identity.
SPARKLE_FRAMEWORK="${BIN_PATH}/Sparkle.framework"
test -d "${SPARKLE_FRAMEWORK}"
ditto "${SPARKLE_FRAMEWORK}" "${APP_DIR}/Contents/Frameworks/Sparkle.framework"
for component in "${APP_DIR}/Contents/Frameworks/Sparkle.framework/Versions/B/Autoupdate" \
  "${APP_DIR}/Contents/Frameworks/Sparkle.framework/Versions/B/Updater.app" \
  "${APP_DIR}/Contents/Frameworks/Sparkle.framework/Versions/B/XPCServices/Downloader.xpc" \
  "${APP_DIR}/Contents/Frameworks/Sparkle.framework/Versions/B/XPCServices/Installer.xpc" \
  "${APP_DIR}/Contents/Frameworks/Sparkle.framework"; do
  codesign --force --sign "${CODE_SIGN_IDENTITY}" ${SIGN_FLAGS[@]+"${SIGN_FLAGS[@]}"} "$component"
done

# The app dlopen()s the SDK from Contents/Frameworks first, so no rpath or
# install_name surgery is needed.
if [[ -d "${ICUE_SDK_FRAMEWORK}" ]]; then
  log "Embedding iCUE SDK from ${ICUE_SDK_FRAMEWORK}"
  cp -R "${ICUE_SDK_FRAMEWORK}" "${APP_DIR}/Contents/Frameworks/"
else
  warn "iCUE SDK not found at ${ICUE_SDK_FRAMEWORK}."
  if [[ "${CODE_SIGN_IDENTITY}" != "-" && "${REQUIRE_ICUE_SDK}" == "1" ]]; then # The SDK volume may have been unmounted while Swift was building; do not approve a candidate without its required lighting library.
    printf '\033[31m error:\033[0m the required iCUE SDK is no longer available; candidate packaging failed.\n' >&2
    exit 1
  fi
  warn "Corsair lighting is unavailable without the SDK. Exact-device Karabiner"
  warn "input and Razer lighting are separate. See docs/SETUP.md. Set ICUE_SDK_FRAMEWORK to"
  warn "point at iCUESDK.framework and re-run to embed it."
fi

# The portable default remains ad-hoc, but a real identity can be supplied for
# a stable designated requirement. That lets macOS retain Accessibility
# approval across rebuilt bundles installed at the same path.
if [[ "${CODE_SIGN_IDENTITY}" == "-" ]]; then
  log "Signing (ad-hoc)"
else
  log "Signing (${CODE_SIGN_IDENTITY})"
fi
if ! codesign --force --sign "${CODE_SIGN_IDENTITY}" ${SIGN_FLAGS[@]+"${SIGN_FLAGS[@]}"} \
  "${APP_DIR}/Contents/MacOS/agentic-mouse-doctor"; then
  printf '\033[31m error:\033[0m codesign failed for the bundled doctor; refusing to continue.\n' >&2
  exit 1
fi
if ! codesign --force --sign "${CODE_SIGN_IDENTITY}" ${SIGN_FLAGS[@]+"${SIGN_FLAGS[@]}"} "${SUPERVISOR_APP_DIR}"; then
  printf '\033[31m error:\033[0m codesign failed for the runtime supervisor; refusing to continue.\n' >&2
  exit 1
fi

# Sign the app bundle without --deep. The embedded iCUE framework is an
# independently signed vendor binary; --deep would rewrite that audited binary
# even though its existing nested signature is already valid.
if ! codesign --force --sign "${CODE_SIGN_IDENTITY}" ${SIGN_FLAGS[@]+"${SIGN_FLAGS[@]}"} ${APP_SIGN_FLAGS[@]+"${APP_SIGN_FLAGS[@]}"} "${APP_DIR}"; then
  printf '\033[31m error:\033[0m codesign failed for %s; refusing to produce an installable app.\n' \
    "${CODE_SIGN_IDENTITY}" >&2
  exit 1
fi

if ! codesign --verify --deep --strict "${APP_DIR}"; then
  printf '\033[31m error:\033[0m signature verification failed; refusing to continue.\n' >&2
  exit 1
fi

python3 "${REPO_ROOT}/Scripts/check-packaged-launch.py" "${APP_DIR}"

if [[ "${INSTALL_CANDIDATE}" == "1" ]]; then
  python3 "${REPO_ROOT}/Scripts/install-provenance.py" verify --candidate "${APP_DIR}"
  # Record the exact successfully signed candidate only after all packaging and
  # signature gates pass. A failed candidate never consumes either version.
  LATEST_MARKETING_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${INFO_PLIST}")"
  LATEST_BUILD_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleVersion' "${INFO_PLIST}")"
  if [[ "${LATEST_MARKETING_VERSION}" != "${CURRENT_MARKETING_VERSION}" \
    || "${LATEST_BUILD_VERSION}" != "${CURRENT_BUILD_VERSION}" ]]; then
    printf '\033[31m error:\033[0m source version changed during packaging; refusing to advance it or approve this candidate.\n' >&2
    exit 75
  fi
  bash "${REPO_ROOT}/Scripts/update-app-version.sh" \
    "${INFO_PLIST}" \
    "${PACKAGE_MARKETING_VERSION}" \
    "${PACKAGE_BUILD_VERSION}"
  log "Recorded signed candidate ${PACKAGE_VERSION_LABEL}"
fi

log "Done: ${APP_DIR} (${PACKAGE_VERSION_LABEL})"
if [[ "${CODE_SIGN_IDENTITY}" == "-" ]]; then
  cat <<EOF

Ad-hoc development bundle only. Do not move this build to /Applications: its
identity is not stable enough for Accessibility permission. Use the documented
Developer-ID install-candidate command in docs/SETUP.md instead.
EOF
  exit 0
fi
cat <<EOF

Next steps (all manual, none of them performed by this script):

  Follow docs/SETUP.md for first installation or a guarded update.
  Preserve the installed app and live configuration before changing them.
  Install only the complete agentic-mouse-runtime.json Karabiner artifact.
  Keep this signed app at /Applications/AgenticMouse.app across updates.
  Launching it registers its login supervisor; use Quit Agentic Mouse to stop it.
  Add that exact path in System Settings > Privacy & Security > Accessibility.
  Preserve an existing config; the example is optional for a first setup.

  Read-only diagnostics:
    ${APP_DIR}/Contents/MacOS/agentic-mouse-doctor config
    ${APP_DIR}/Contents/MacOS/agentic-mouse-doctor icue
EOF
