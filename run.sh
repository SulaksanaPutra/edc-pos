#!/usr/bin/env bash
set -euo pipefail

# AegisTill mPOS — Interactive Dev, Demo, Test & Build Runner
#
# Usage:
#   ./run.sh                    # Open interactive menu
#   ./run.sh staging            # Run staging app (with Mockoon BFF)
#   ./run.sh staging-no-chaos   # Run staging app with ENABLE_CHAOS=false
#   ./run.sh prod               # Run production flavor
#   ./run.sh demo               # Hands-free E2E demo (2s pause/step)
#   ./run.sh e2e                # Full E2E test (fast, no pauses)
#   ./run.sh test               # flutter analyze + flutter test
#   ./run.sh tier1              # Tier 1 changed-files gate
#   ./run.sh tier1-strict       # Tier 1 full strict gate (mirrors CI)
#   ./run.sh self-test          # Tier 1 self-test (synthetic violations)
#   ./run.sh golden             # Tier 2 visual golden audit
#   ./run.sh build-apk          # Build release APK + chaos-strip audit
#   ./run.sh devices            # List connected Flutter devices
#
# Options (can precede or follow subcommand):
#   -d, --device <id>           Target Flutter device (default: emulator-5554)
#   --port <port>               Mockoon BFF port (default: 3001)
#   --step-ms <ms>              Hands-free demo pause per step (default: 2000)
#   --bff-url <url>             Override BFF_BASE_URL explicitly

DEVICE="${AEGIS_DEVICE:-emulator-5554}"
MOCKOON_PORT="${AEGIS_MOCKOON_PORT:-3001}"
STEP_MS="${AEGIS_STEP_MS:-2000}"
BFF_URL="${AEGIS_BFF_URL:-}"
ACTION=""

# Use fvm only when both fvm and .fvm/ are present
if command -v fvm >/dev/null 2>&1 && [[ -d ".fvm" ]]; then
  FLUTTER_CMD=(fvm flutter)
  DART_CMD=(fvm dart)
else
  FLUTTER_CMD=(flutter)
  DART_CMD=(dart)
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--device)
      DEVICE="${2:-}"
      shift 2
      ;;
    --port)
      MOCKOON_PORT="${2:-3001}"
      shift 2
      ;;
    --step-ms)
      STEP_MS="${2:-2000}"
      shift 2
      ;;
    --bff-url)
      BFF_URL="${2:-}"
      shift 2
      ;;
    -h|--help)
      sed -n '3,26p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    -*)
      echo "Unknown option: $1 (use --help for usage)" >&2
      exit 1
      ;;
    *)
      ACTION="$1"
      shift
      ;;
  esac
done

resolve_bff_url() {
  if [[ -n "$BFF_URL" ]]; then
    echo "$BFF_URL"
    return
  fi
  if [[ "$DEVICE" == emulator-* ]]; then
    echo "http://10.0.2.2:${MOCKOON_PORT}"
  else
    echo "http://localhost:${MOCKOON_PORT}"
  fi
}

check_mockoon() {
  if command -v lsof >/dev/null 2>&1; then
    if ! lsof -i ":${MOCKOON_PORT}" -sTCP:LISTEN >/dev/null 2>&1; then
      echo ""
      echo "⚠️  Mockoon is not listening on port ${MOCKOON_PORT}."
      echo "   Start Mockoon with tool/mockoon/aegistill_bff_mockoon.json so operators & catalog load."
      echo ""
    fi
  fi
}

run_action() {
  local cmd="$1"
  local url
  url="$(resolve_bff_url)"

  case "$cmd" in
    staging)
      check_mockoon
      echo "▶ Running Staging App on ${DEVICE} (BFF: ${url}, Demo PIN: 123456)"
      "${FLUTTER_CMD[@]}" run -t lib/main_staging.dart -d "$DEVICE" \
        --dart-define="BFF_BASE_URL=${url}"
      ;;
    staging-no-chaos)
      check_mockoon
      echo "▶ Running Staging App (No Chaos) on ${DEVICE} (BFF: ${url})"
      "${FLUTTER_CMD[@]}" run -t lib/main_staging.dart -d "$DEVICE" \
        --dart-define="BFF_BASE_URL=${url}" \
        --dart-define=ENABLE_CHAOS=false
      ;;
    prod)
      echo "▶ Running Production App on ${DEVICE}"
      "${FLUTTER_CMD[@]}" run -t lib/main_production.dart -d "$DEVICE" \
        --dart-define=ENABLE_CHAOS=false
      ;;
    demo)
      check_mockoon
      echo "▶ Running Hands-Free E2E Demo on ${DEVICE} (BFF: ${url}, Pause: ${STEP_MS}ms)"
      "${FLUTTER_CMD[@]}" test integration_test/app_e2e_test.dart -d "$DEVICE" \
        --dart-define="BFF_BASE_URL=${url}" \
        --dart-define=HUMAN_REVIEW=true \
        --dart-define="REVIEW_STEP_MS=${STEP_MS}"
      ;;
    e2e)
      check_mockoon
      echo "▶ Running Fast E2E Test on ${DEVICE} (BFF: ${url})"
      "${FLUTTER_CMD[@]}" test integration_test/app_e2e_test.dart -d "$DEVICE" \
        --dart-define="BFF_BASE_URL=${url}"
      ;;
    test)
      echo "▶ Running flutter analyze & flutter test"
      "${FLUTTER_CMD[@]}" analyze
      "${FLUTTER_CMD[@]}" test
      ;;
    tier1)
      echo "▶ Running Tier 1 Gate (changed files)"
      "${DART_CMD[@]}" run verifications/tier1/run_tier1_local.dart --aspect=changed
      ;;
    tier1-strict)
      echo "▶ Running Tier 1 Full Strict Gate"
      "${DART_CMD[@]}" run verifications/tier1/run_tier1_local.dart --strict
      ;;
    self-test)
      echo "▶ Running Tier 1 Self-Test"
      "${DART_CMD[@]}" run verifications/tier1/verify_self_test.dart
      ;;
    golden)
      echo "▶ Running Tier 2 Visual Golden Audit"
      "${DART_CMD[@]}" run verifications/tier2/golden_audit_runner.dart
      ;;
    build-apk)
      echo "▶ Building Production Release APK + Chaos-Strip Audit"
      "${FLUTTER_CMD[@]}" build apk --release -t lib/main_production.dart \
        --dart-define=ENABLE_CHAOS=false
      "${DART_CMD[@]}" run verifications/tier2/verify_prod_chaos_stripped.dart \
        --apk=build/app/outputs/flutter-apk/app-release.apk
      ;;
    devices)
      "${FLUTTER_CMD[@]}" devices
      ;;
    pub-get)
      "${FLUTTER_CMD[@]}" pub get
      ;;
    *)
      echo "Unknown command: $cmd (use --help for usage)" >&2
      return 1
      ;;
  esac
}

change_settings() {
  echo ""
  echo "Current settings:"
  echo "  Device:       ${DEVICE}"
  echo "  Mockoon port: ${MOCKOON_PORT}"
  echo "  Demo pause:   ${STEP_MS}ms"
  echo ""
  "${FLUTTER_CMD[@]}" devices || true
  echo ""
  read -r -p "Device ID [${DEVICE}]: " input_device
  [[ -n "$input_device" ]] && DEVICE="$input_device"
  read -r -p "Mockoon port [${MOCKOON_PORT}]: " input_port
  [[ -n "$input_port" ]] && MOCKOON_PORT="$input_port"
  read -r -p "Demo pause ms [${STEP_MS}]: " input_step
  [[ -n "$input_step" ]] && STEP_MS="$input_step"
}

show_menu() {
  while true; do
    local url
    url="$(resolve_bff_url)"
    echo ""
    echo "============================================================"
    echo "  AegisTill mPOS Runner"
    echo "  Device: ${DEVICE} | BFF: ${url} | Demo PIN: 123456"
    echo "============================================================"
    echo "  RUN APP"
    echo "    1) Run Staging App (with Chaos Console & Mockoon BFF)"
    echo "    2) Run Staging App (Chaos Disabled)"
    echo "    3) Run Production App"
    echo ""
    echo "  DEMO & E2E"
    echo "    4) Run Hands-Free Demo E2E (${STEP_MS}ms pauses)"
    echo "    5) Run Full E2E Test (fast, no pauses)"
    echo ""
    echo "  TESTS & VERIFICATION"
    echo "    6) Flutter Analyze + Unit/Widget Tests"
    echo "    7) Tier 1 Gate (changed files)"
    echo "    8) Tier 1 Gate (full --strict)"
    echo "    9) Tier 1 Self-Test"
    echo "   10) Tier 2 Visual Golden Audit"
    echo ""
    echo "  BUILD & UTILS"
    echo "   11) Build Production Release APK + Chaos-Strip Audit"
    echo "   12) List Flutter Devices"
    echo "   13) Flutter Pub Get"
    echo "   14) Change Device / Port / Demo Pacing"
    echo "    0) Exit"
    echo "============================================================"
    read -r -p "Select an option [0-14]: " choice
    echo ""

    case "$choice" in
      1)  run_action staging || true ;;
      2)  run_action staging-no-chaos || true ;;
      3)  run_action prod || true ;;
      4)  run_action demo || true ;;
      5)  run_action e2e || true ;;
      6)  run_action test || true ;;
      7)  run_action tier1 || true ;;
      8)  run_action tier1-strict || true ;;
      9)  run_action self-test || true ;;
      10) run_action golden || true ;;
      11) run_action build-apk || true ;;
      12) run_action devices || true ;;
      13) run_action pub-get || true ;;
      14) change_settings ;;
      0|q|Q) echo "Bye!"; exit 0 ;;
      *) echo "Invalid selection: $choice" ;;
    esac
  done
}

if [[ -n "$ACTION" ]]; then
  run_action "$ACTION"
else
  show_menu
fi
