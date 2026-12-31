#!/usr/bin/env bash
set -euo pipefail

# Captures POS UI screenshots across all routes, tabs, modals,
# drawers, empty/error states, and simulated soft-keyboard-open states
# for both landscape tablet (1180x820) and portrait Smart EDC (390x844).
# Saved as tools/screenshots/<orientation>/<tenant>/<area>/<screen>/<name>.png
#
# Usage:
#   ./tools/screenshots.sh [--clean] [--filter <pattern>] [--orientation <both|landscape|portrait>] [--help]
#
# Options:
#   --clean                     Remove existing tools/screenshots/ directory before capturing.
#   --filter <pattern>          Run only matching test group(s) (passed to --plain-name).
#   --orientation <mode>        Target orientation: both (default), landscape, or portrait.
#   -h, --help                  Show this help message.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_FILE="test/qa_screenshot_capture_test.dart"
MANIFEST_FILE="tools/screenshot_manifest.txt"
OUT_DIR="tools/screenshots"
LANDSCAPE_OUT_DIR="tools/screenshots/landscape"
PORTRAIT_OUT_DIR="tools/screenshots/portrait"
CLEAN=false
FILTER=""
ORIENTATION="both"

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
    --orientation)
      if [[ $# -lt 2 ]]; then
        echo "Error: --orientation requires one of: both, landscape, portrait." >&2
        exit 1
      fi
      ORIENTATION="$2"
      shift 2
      ;;
    -h|--help)
      sed -n '3,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $1 (use --help for usage)" >&2
      exit 1
      ;;
  esac
done

case "$ORIENTATION" in
  both|landscape|portrait)
    ;;
  *)
    echo "Error: Invalid --orientation '$ORIENTATION'. Expected: both, landscape, or portrait." >&2
    exit 1
    ;;
esac

cd "$ROOT_DIR"

if [[ ! -f "$TEST_FILE" ]]; then
  echo "Error: $TEST_FILE not found in $ROOT_DIR." >&2
  exit 1
fi

if [[ ! -f "$MANIFEST_FILE" ]]; then
  echo "Error: $MANIFEST_FILE not found in $ROOT_DIR." >&2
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

run_orientation() {
  local mode="$1"
  local target_dir="$2"
  local args=(
    test "$TEST_FILE"
    --reporter expanded
    "--dart-define=SCREENSHOT_ORIENTATION=$mode"
    "--dart-define=SCREENSHOT_OUT_DIR=$target_dir"
  )
  if [[ -n "$FILTER" ]]; then
    args+=(--plain-name "$FILTER")
  fi

  echo ""
  echo "=== Capturing $mode -> $target_dir/ ==="
  echo "Running: ${FLUTTER_CMD[*]} ${args[*]}"
  set +e
  "${FLUTTER_CMD[@]}" "${args[@]}"
  local exit_code=$?
  set -e
  return "$exit_code"
}

print_inventory() {
  local label="$1"
  local base_dir="$2"
  echo ""
  echo "=== Screenshot Inventory: $label ($base_dir/) ==="
  if [[ -d "$base_dir" ]]; then
    local total=0
    for dir in "$base_dir"/*/*/; do
      [[ -d "$dir" ]] || continue
      local dir_name
      dir_name="${dir#"$base_dir"/}"
      dir_name="${dir_name%/}"
      local count
      count=$(find "$dir" -type f -name '*.png' | wc -l | tr -d ' ')
      total=$((total + count))
      printf "  %-28s %3d PNGs\n" "${dir_name}/" "$count"
    done
    echo "  -----------------------------------"
    printf "  %-28s %3d PNGs\n" "Total" "$total"
  fi
}

verify_manifest() {
  local label="$1"
  local target_dir="$2"
  local missing=0
  local expected=0
  while IFS= read -r rel_path || [[ -n "$rel_path" ]]; do
    [[ -z "$rel_path" || "$rel_path" == \#* ]] && continue
    expected=$((expected + 1))
    local check_path="${rel_path/#screenshots\//$target_dir/}"
    if [[ ! -s "$check_path" ]]; then
      echo "ERROR: Missing or empty $label screenshot: $check_path" >&2
      missing=$((missing + 1))
    fi
  done < "$MANIFEST_FILE"
  echo "Manifest check ($label): $((expected - missing))/$expected PNGs verified from $MANIFEST_FILE."
  if [[ "$missing" -gt 0 ]]; then
    echo "FAILED: $missing $label screenshot(s) missing or empty." >&2
    return 1
  fi
  return 0
}

FINAL_EXIT=0

if [[ "$ORIENTATION" == "both" || "$ORIENTATION" == "landscape" ]]; then
  run_orientation "landscape" "$LANDSCAPE_OUT_DIR" || FINAL_EXIT=$?
fi

if [[ "$ORIENTATION" == "both" || "$ORIENTATION" == "portrait" ]]; then
  run_orientation "portrait" "$PORTRAIT_OUT_DIR" || FINAL_EXIT=$?
fi

if [[ "$ORIENTATION" == "both" || "$ORIENTATION" == "landscape" ]]; then
  print_inventory "landscape (1180x820)" "$LANDSCAPE_OUT_DIR"
fi

if [[ "$ORIENTATION" == "both" || "$ORIENTATION" == "portrait" ]]; then
  print_inventory "portrait (390x844)" "$PORTRAIT_OUT_DIR"
fi

if [[ -z "$FILTER" ]]; then
  if [[ "$ORIENTATION" == "both" || "$ORIENTATION" == "landscape" ]]; then
    verify_manifest "landscape" "$LANDSCAPE_OUT_DIR" || exit 1
  fi
  if [[ "$ORIENTATION" == "both" || "$ORIENTATION" == "portrait" ]]; then
    verify_manifest "portrait" "$PORTRAIT_OUT_DIR" || exit 1
  fi
fi

exit "$FINAL_EXIT"
