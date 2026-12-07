#!/usr/bin/env bash
# One place for every check, so hooks and humans run the same commands.
#   scripts/test.sh fast   -> lint + WortwegCore unit tests (seconds; pre-commit)
#   scripts/test.sh full   -> fast + app unit tests + UI tests on the simulator (pre-push)
set -euo pipefail
cd "$(dirname "$0")/.."

MODE="${1:-fast}"
SIMULATOR="${WORTWEG_SIMULATOR:-iPhone 17}"
LINT_PATHS=(wortweg WortwegWidget wortwegTests wortwegUITests WortwegCore/Sources WortwegCore/Tests)

echo "==> swift format lint"
xcrun swift-format lint --strict --recursive --parallel "${LINT_PATHS[@]}"

echo "==> WortwegCore: swift test"
(cd WortwegCore && swift test --quiet)

if [[ "$MODE" == "full" ]]; then
    echo "==> App: xcodebuild test on $SIMULATOR"
    xcodebuild test \
        -project wortweg.xcodeproj \
        -scheme wortweg \
        -destination "platform=iOS Simulator,name=$SIMULATOR" \
        -quiet
fi

echo "==> all checks passed ($MODE)"
