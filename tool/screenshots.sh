#!/usr/bin/env bash
set -euo pipefail

# Captures AegisTill mPOS UI screenshots across all routes, tabs, modals,
# drawers, empty/error states, and simulated soft-keyboard-open states.
#
# Usage:
#   ./tool/capture_screenshots.sh [--clean] [--filter <pattern>] [--help]
#
# Options:
#   --clean             Remove existing screenshots/ directory before capturing.
#   --filter <pattern>  Run only matching test group(s) (passed to --plain-name).
#   -h, --help          Show this help message.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_FILE="test/qa_screenshot_capture_test.dart"
OUT_DIR="screenshots"
CLEAN=false
FILTER=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --clean)
      CLEAN=true
      shift
      ;;
    --filter)
      if [[ $# -lt 2 ]]; then
        echo "Error: --filter requires a pattern argument." >&2
        exit 1
      fi
      FILTER="$2"
      shift 2
      ;;
    -h|--help)
      sed -n '3,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $1 (use --help for usage)" >&2
      exit 1
      ;;
  esac
done

cd "$ROOT_DIR"

if [[ ! -f "$TEST_FILE" ]]; then
  echo "Error: $TEST_FILE not found in $ROOT_DIR." >&2
  exit 1
fi

# Resolve Flutter binary (explicit FLUTTER_BIN > fvm > PATH).
if [[ -n "${FLUTTER_BIN:-}" ]]; then
  FLUTTER_CMD=("$FLUTTER_BIN")
elif command -v fvm >/dev/null 2>&1; then
  FLUTTER_CMD=(fvm flutter)
elif command -v flutter >/dev/null 2>&1; then
  FLUTTER_CMD=(flutter)
else
  echo "Error: Neither fvm nor flutter found in PATH. Set FLUTTER_BIN=/path/to/flutter." >&2
  exit 1
fi

if [[ "$CLEAN" == true && -d "$OUT_DIR" ]]; then
  echo "Cleaning existing $OUT_DIR/..."
  rm -rf "$OUT_DIR"
fi

mkdir -p "$OUT_DIR"

ARGS=(test "$TEST_FILE" --reporter expanded)
if [[ -n "$FILTER" ]]; then
  ARGS+=(--plain-name "$FILTER")
fi

echo "Running: ${FLUTTER_CMD[*]} ${ARGS[*]}"
set +e
"${FLUTTER_CMD[@]}" "${ARGS[@]}"
TEST_EXIT=$?
set -e

echo ""
echo "=== Screenshot Inventory ($OUT_DIR/) ==="
if [[ -d "$OUT_DIR" ]]; then
  TOTAL=0
  for dir in "$OUT_DIR"/*/; do
    [[ -d "$dir" ]] || continue
    count=$(find "$dir" -maxdepth 1 -type f -name '*.png' | wc -l | tr -d ' ')
    TOTAL=$((TOTAL + count))
    printf "  %-28s %3d PNGs\n" "$(basename "$dir")/" "$count"
  done
  echo "  -----------------------------------"
  printf "  %-28s %3d PNGs\n" "Total" "$TOTAL"
fi

exit "$TEST_EXIT"
