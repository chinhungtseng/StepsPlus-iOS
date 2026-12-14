#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

RUN_LINT=true
RUN_UNIT_TESTS=true
RUN_UI_TESTS=false
DESTINATION="platform=iOS Simulator,name=iPhone 17 Pro"
RESULT_BUNDLE=""

for arg in "$@"; do
    case "$arg" in
        --fast)
            RUN_UNIT_TESTS=false
            RUN_UI_TESTS=false
            ;;
        --skip-lint)
            RUN_LINT=false
            ;;
        --unit-only)
            RUN_UNIT_TESTS=true
            RUN_UI_TESTS=false
            ;;
        --ui-only)
            RUN_UNIT_TESTS=false
            RUN_UI_TESTS=true
            ;;
        --ui-tests)
            RUN_UNIT_TESTS=true
            RUN_UI_TESTS=true
            ;;
        --destination=*)
            DESTINATION="${arg#*=}"
            ;;
        --result-bundle=*)
            RESULT_BUNDLE="${arg#*=}"
            ;;
        *)
            echo "Unknown option: $arg"
            echo "Usage: $0 [--fast] [--skip-lint] [--unit-only] [--ui-only] [--ui-tests] [--destination=<dest>] [--result-bundle=<path>]"
            exit 2
            ;;
    esac
done

if [[ "$RUN_LINT" == "true" ]]; then
    echo "==> [1/4] Locating Apple swift-format..."
    SWIFT_FORMAT="$(xcrun --find swift-format 2>/dev/null || true)"
    if [[ -z "$SWIFT_FORMAT" ]]; then
        TOOLCHAIN_SF="/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift-format"
        if [[ -x "$TOOLCHAIN_SF" ]]; then
            SWIFT_FORMAT="$TOOLCHAIN_SF"
        else
            echo "ERROR: swift-format not found in Xcode toolchain."
            exit 1
        fi
    fi

    echo "==> [2/4] Running strict Swift lint (swift-format)..."
    "$SWIFT_FORMAT" lint --configuration .swift-format --strict --recursive \
        GaitFit GaitFitWidget GaitFitTests GaitFitUITests

    echo "==> [3/4] Running security & vulnerability static audit..."
    PROD_DIRS=(GaitFit GaitFitWidget)

    # Disallow force-casts and force-try in production sources
    if grep -rnE '\bas!|\btry!' "${PROD_DIRS[@]}" --include='*.swift'; then
        echo "SECURITY/SAFETY ERROR: Found unsafe force-cast (as!) or force-try (try!) in production sources."
        exit 1
    fi

    # Disallow raw print() in production sources (use OSLog with privacy controls instead)
    if grep -rnE '\bprint\s*\(' "${PROD_DIRS[@]}" --include='*.swift'; then
        echo "SECURITY ERROR: Found raw print() in production sources. Use os.Logger instead."
        exit 1
    fi

    # Scan for hardcoded secrets or credentials
    if grep -rnE '(BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY|AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{20,})' \
        GaitFit GaitFitWidget GaitFitTests GaitFitUITests; then
        echo "SECURITY ERROR: Potential hardcoded secret detected."
        exit 1
    fi

    # Scan for insecure HTTP URLs in Swift sources
    if grep -rnE 'http://' "${PROD_DIRS[@]}" --include='*.swift'; then
        echo "SECURITY ERROR: Insecure http:// URL found in production sources."
        exit 1
    fi

    # Disallow ATS bypasses in Info.plist files
    if grep -rn 'NSAllowsArbitraryLoads' GaitFit GaitFitWidget --include='*.plist'; then
        echo "SECURITY ERROR: NSAllowsArbitraryLoads found in Info.plist."
        exit 1
    fi

    # Validate all plist, privacy manifest, and entitlements files
    for plist in \
        GaitFit/Resources/Info.plist \
        GaitFit/Resources/GaitFit.entitlements \
        GaitFit/Resources/PrivacyInfo.xcprivacy \
        GaitFitWidget/Info.plist \
        GaitFitWidget/GaitFitWidget.entitlements \
        GaitFitWidget/PrivacyInfo.xcprivacy; do
        if [[ ! -f "$plist" ]]; then
            echo "COMPLIANCE ERROR: Missing required file $plist."
            exit 1
        fi
        plutil -lint "$plist" >/dev/null
    done

    # Verify App Store compliance keys (Privacy Manifest UserDefaults reason, Export Compliance, no silent audio)
    for manifest in GaitFit/Resources/PrivacyInfo.xcprivacy GaitFitWidget/PrivacyInfo.xcprivacy; do
        if ! grep -q 'NSPrivacyAccessedAPICategoryUserDefaults' "$manifest"; then
            echo "COMPLIANCE ERROR: Missing UserDefaults Required Reason API in $manifest."
            exit 1
        fi
    done
    if ! grep -q 'ITSAppUsesNonExemptEncryption' GaitFit/Resources/Info.plist; then
        echo "COMPLIANCE ERROR: Missing ITSAppUsesNonExemptEncryption in GaitFit/Resources/Info.plist."
        exit 1
    fi
    if grep -q '<string>audio</string>' GaitFit/Resources/Info.plist; then
        echo "COMPLIANCE ERROR: Silent background audio mode (UIBackgroundModes: audio) is disallowed."
        exit 1
    fi
    if grep -rn 'com\.test\.GaitFit' "${PROD_DIRS[@]}" GaitFit.xcodeproj/project.pbxproj; then
        echo "COMPLIANCE ERROR: Placeholder bundle identifier com.test.GaitFit found in production files."
        exit 1
    fi

    # Verify HealthKit entitlement is present in both main app and interactive widget extension
    for ent in GaitFit/Resources/GaitFit.entitlements GaitFitWidget/GaitFitWidget.entitlements; do
        if ! grep -q 'com.apple.developer.healthkit' "$ent"; then
            echo "CONFIG ERROR: Missing com.apple.developer.healthkit in $ent."
            exit 1
        fi
    done

    echo "    Security & plist audit passed."
fi

if [[ "$RUN_UNIT_TESTS" == "false" && "$RUN_UI_TESTS" == "false" ]]; then
    echo "==> [4/4] Skipping xcodebuild tests (--fast mode)."
    echo "PRESUBMIT PASSED (fast mode)."
    exit 0
fi

DERIVED_DATA="${TMPDIR:-/tmp}/gaitfit-presubmit-dd"

run_xcode_suite() {
    local target="$1"
    local label="$2"
    local bundle_path="$3"

    local effective_bundle="$bundle_path"
    local cleanup_bundle=false
    if [[ -z "$effective_bundle" ]]; then
        effective_bundle="${TMPDIR:-/tmp}/gaitfit-${target}.xcresult"
        cleanup_bundle=true
    fi

    rm -rf "$effective_bundle"
    mkdir -p "$(dirname "$effective_bundle")"

    local cmd=(
        xcodebuild test
        -project GaitFit.xcodeproj
        -scheme GaitFit
        -destination "$DESTINATION"
        -derivedDataPath "$DERIVED_DATA"
        -only-testing:"$target"
        -resultBundlePath "$effective_bundle"
        -quiet
    )

    echo "==> Running $label ($target) on '$DESTINATION'..."
    local status=0
    "${cmd[@]}" || status=$?

    if [[ "$status" -ne 0 && -d "$effective_bundle" ]]; then
        echo "==> Failure summary from $effective_bundle:"
        xcrun xcresulttool get test-results summary --path "$effective_bundle" || true
    fi

    if [[ "$cleanup_bundle" == "true" ]]; then
        rm -rf "$effective_bundle"
    fi

    return "$status"
}

if [[ "$RUN_UNIT_TESTS" == "true" ]]; then
    UNIT_BUNDLE=""
    if [[ -n "$RESULT_BUNDLE" && "$RUN_UI_TESTS" == "false" ]]; then
        UNIT_BUNDLE="$RESULT_BUNDLE"
    fi
    run_xcode_suite "GaitFitTests" "unit tests" "$UNIT_BUNDLE"
fi

if [[ "$RUN_UI_TESTS" == "true" ]]; then
    UI_BUNDLE=""
    if [[ -n "$RESULT_BUNDLE" ]]; then
        UI_BUNDLE="$RESULT_BUNDLE"
    fi
    run_xcode_suite "GaitFitUITests" "E2E UI regression tests" "$UI_BUNDLE"
fi

rm -rf "$DERIVED_DATA"
echo "ALL PRESUBMIT CHECKS PASSED."
