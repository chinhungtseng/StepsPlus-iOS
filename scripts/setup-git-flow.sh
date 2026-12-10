#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "==> Configuring repository Git hooks (.githooks)..."
git config core.hooksPath .githooks

chmod +x .githooks/pre-commit .githooks/commit-msg .githooks/pre-push scripts/presubmit.sh scripts/setup-git-flow.sh

echo "==> Verifying local toolchain..."
xcodebuild -version

SWIFT_FORMAT="$(xcrun --find swift-format 2>/dev/null || true)"
if [[ -z "$SWIFT_FORMAT" ]]; then
    SWIFT_FORMAT="/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift-format"
fi

if [[ -x "$SWIFT_FORMAT" ]]; then
    echo "swift-format: $("$SWIFT_FORMAT" --version)"
else
    echo "WARNING: swift-format not found. Ensure Xcode 16+ is selected via xcode-select."
fi

echo "==> Running fast presubmit self-check..."
./scripts/presubmit.sh --fast

echo ""
echo "Git workflow setup complete!"
echo "  - Direct commits/pushes to 'main' are blocked locally."
echo "  - Conventional Commits are enforced on every commit."
echo "  - Fast lint + security checks run on commit; unit tests run on protected pushes."
echo "  - See docs/DEVELOPMENT_WORKFLOW.md for the full branching & GitHub Ruleset guide."
