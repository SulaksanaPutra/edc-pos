#!/usr/bin/env bash
set -euo pipefail

# POS — Interactive Dev, Demo, Test & Build Runner
#
# Usage:
#   ./run.sh                    # Open interactive menu
#   ./run.sh staging            # Run staging app (auto-starts emulator, Mockoon & Simulator Lab)
#   ./run.sh staging-no-chaos   # Run staging app with ENABLE_CHAOS=false
#   ./run.sh simulator          # Start Mockoon BFF + Visual Simulator Lab web UI only
#   ./run.sh restart-mockoon    # Restart Mockoon BFF only (keeps Flutter app & simulator running)
#   ./run.sh restart-sim        # Restart Simulator Lab / HTML server only (alias: restart-html)
#   ./run.sh restart-all        # Restart both Mockoon BFF & Simulator Lab
#   ./run.sh prod               # Run production flavor
#   ./run.sh demo               # Hands-free E2E demo (2s pause/step)
#   ./run.sh e2e                # Full E2E test, each test with the store it needs
#   ./run.sh e2e --only 264     # Only E2E tests with "264" in the file name
#   ./run.sh test               # flutter analyze + flutter test
#   ./run.sh tier1              # Tier 1 changed-files gate
#   ./run.sh tier1-strict       # Tier 1 full strict gate (run before a PR)
#   ./run.sh self-test          # Tier 1 self-test (synthetic violations)
#   ./run.sh install-hooks      # Run the Tier 1 gate before every git push
#   ./run.sh golden             # Tier 2 visual golden audit
#   ./run.sh build-apk          # Build release APK + chaos-strip audit
#   ./run.sh devices            # List connected Flutter devices
#
# Options (can precede or follow subcommand):
#   -d, --device <id>           Target Flutter device (default: auto-detect or prompt emulator)
#   --port <port>               Mockoon BFF port (default: 3001)
#   --sim-port <port>           Simulator Lab proxy & UI port (default: 3002)
#   --env <file>                Env file passed via --dart-define-from-file (default: .env.local / .env.production)
#   --step-ms <ms>              Hands-free demo pause per step (default: 2000)
#   --only <text>               Run only the E2E tests with this text in the file name (e2e, demo)
#   --bff-url <url>             Override BFF_BASE_URL explicitly (skips auto-Mockoon)
#   --no-mockoon                Do not auto-start Mockoon CLI
#   --no-sim                    Do not auto-start Simulator Lab (talk to Mockoon directly)

DEVICE="${POS_DEVICE:-}"
DEVICE_EXPLICIT=false
[[ -n "$DEVICE" ]] && DEVICE_EXPLICIT=true
MOCKOON_PORT="${POS_MOCKOON_PORT:-3001}"
MOCKOON_DATA="tools/mockoon/bff_mockoon.json"
AUTO_MOCKOON="${POS_AUTO_MOCKOON:-1}"
MOCKOON_PID=""
SIM_PORT="${POS_SIM_PORT:-3002}"
SIM_SCRIPT="tools/simulator/server.mjs"
AUTO_SIM="${POS_AUTO_SIM:-1}"
SIM_PID=""
ENV_FILE="${POS_ENV_FILE:-}"
STEP_MS="${POS_STEP_MS:-2000}"
BFF_URL="${POS_BFF_URL:-}"
E2E_ONLY=""
ACTION=""
DETACH_ON_EXIT=0

# Use fvm only when both fvm and .fvm/ are present
if command -v fvm >/dev/null 2>&1 && [[ -d ".fvm" ]]; then
  FLUTTER_CMD=(fvm flutter)
  DART_CMD=(fvm dart)
else
  FLUTTER_CMD=(flutter)
  DART_CMD=(dart)
fi

cleanup() {
  if [[ "$DETACH_ON_EXIT" == "1" ]]; then
    return 0
  fi
  if [[ -n "${SIM_PID:-}" ]] && kill -0 "$SIM_PID" 2>/dev/null; then
    echo ""
    echo "Stopping auto-started Simulator Lab (PID ${SIM_PID})..."
    kill "$SIM_PID" 2>/dev/null || true
    wait "$SIM_PID" 2>/dev/null || true
    SIM_PID=""
  fi
  if [[ -n "${MOCKOON_PID:-}" ]] && kill -0 "$MOCKOON_PID" 2>/dev/null; then
    echo ""
    echo "Stopping auto-started Mockoon BFF (PID ${MOCKOON_PID})..."
    kill "$MOCKOON_PID" 2>/dev/null || true
    wait "$MOCKOON_PID" 2>/dev/null || true
    MOCKOON_PID=""
  fi
}
trap cleanup EXIT INT TERM

while [[ $# -gt 0 ]]; do
  case "$1" in
    -d|--device)
      DEVICE="${2:-}"
      DEVICE_EXPLICIT=true
      shift 2
      ;;
    --port)
      MOCKOON_PORT="${2:-3001}"
      shift 2
      ;;
    --sim-port)
      SIM_PORT="${2:-3002}"
      shift 2
      ;;
    --env)
      ENV_FILE="${2:-}"
      shift 2
      ;;
    --step-ms)
      STEP_MS="${2:-2000}"
      shift 2
      ;;
    --only)
      E2E_ONLY="${2:-}"
      shift 2
      ;;
    --bff-url)
      BFF_URL="${2:-}"
      shift 2
      ;;
    --no-mockoon)
      AUTO_MOCKOON=0
      shift
      ;;
    --no-sim)
      AUTO_SIM=0
      shift
      ;;
    -h|--help)
      sed -n '3,37p' "$0" | sed 's/^# \{0,1\}//'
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

resolve_env_file() {
  local mode="$1"
  if [[ -n "$ENV_FILE" ]]; then
    echo "$ENV_FILE"
    return
  fi
  if [[ "$mode" == "prod" ]]; then
    if [[ -f ".env.production" ]]; then
      echo ".env.production"
    fi
    return
  fi
  if [[ -f ".env.local" ]]; then
    echo ".env.local"
  elif [[ -f ".env.example" ]]; then
    echo ".env.example"
  fi
}

resolve_bff_url() {
  if [[ -n "$BFF_URL" ]]; then
    echo "$BFF_URL"
    return
  fi
  local target_port="$MOCKOON_PORT"
  if [[ "$AUTO_SIM" == "1" ]] && is_port_listening "$SIM_PORT"; then
    target_port="$SIM_PORT"
  fi
  if [[ "$DEVICE" == emulator-* ]]; then
    echo "http://10.0.2.2:${target_port}"
  else
    echo "http://localhost:${target_port}"
  fi
}

resolve_hardware_sim_url() {
  if [[ "$AUTO_SIM" != "1" ]] || ! is_port_listening "$SIM_PORT"; then
    echo ""
    return
  fi
  if [[ "$DEVICE" == emulator-* ]]; then
    echo "http://10.0.2.2:${SIM_PORT}"
  else
    echo "http://localhost:${SIM_PORT}"
  fi
}

ensure_simulator() {
  if [[ -n "$BFF_URL" ]] || [[ "$AUTO_SIM" != "1" ]]; then
    return 0
  fi

  if is_port_listening "$SIM_PORT"; then
    echo "Simulator Lab already listening on http://localhost:${SIM_PORT}"
    return 0
  fi

  if [[ ! -f "$SIM_SCRIPT" ]]; then
    echo "WARNING: Simulator script not found at ${SIM_SCRIPT}; skipping auto-start."
    return 0
  fi

  if ! command -v node >/dev/null 2>&1; then
    echo "WARNING: Node.js not found; skipping Simulator Lab auto-start."
    return 0
  fi

  local log_file="/tmp/pos_simulator_${SIM_PORT}.log"
  echo -n "Starting Simulator Lab on http://localhost:${SIM_PORT} (log: ${log_file})"
  node "$SIM_SCRIPT" --port "$SIM_PORT" --mockoon "http://127.0.0.1:${MOCKOON_PORT}" >"$log_file" 2>&1 &
  SIM_PID=$!

  local attempt
  for attempt in $(seq 1 40); do
    if is_port_listening "$SIM_PORT"; then
      echo ""
      echo "Simulator Lab started at http://localhost:${SIM_PORT} (PID ${SIM_PID})"
      return 0
    fi
    if ! kill -0 "$SIM_PID" 2>/dev/null; then
      echo ""
      echo "ERROR: Simulator Lab exited unexpectedly. Last log lines:" >&2
      tail -n 20 "$log_file" >&2 || true
      SIM_PID=""
      return 1
    fi
    sleep 0.25
    echo -n "."
  done

  echo ""
  echo "ERROR: Timed out waiting for Simulator Lab on port ${SIM_PORT}." >&2
  return 1
}

is_port_listening() {
  local port="$1"
  if command -v lsof >/dev/null 2>&1; then
    lsof -i ":${port}" -sTCP:LISTEN >/dev/null 2>&1
  elif command -v nc >/dev/null 2>&1; then
    nc -z 127.0.0.1 "$port" >/dev/null 2>&1
  else
    return 1
  fi
}

stop_port_listeners() {
  local port="$1"
  local label="$2"
  local pids=""
  if command -v lsof >/dev/null 2>&1; then
    pids="$(lsof -ti ":${port}" -sTCP:LISTEN 2>/dev/null || true)"
  fi
  if [[ -z "$pids" ]]; then
    echo "No running ${label} found on port ${port}."
    return 0
  fi
  echo "Stopping ${label} on port ${port} (PID: $(echo "$pids" | tr '\n' ' '))..."
  for pid in $pids; do
    kill "$pid" 2>/dev/null || true
  done
  local attempt
  for attempt in $(seq 1 20); do
    if ! is_port_listening "$port"; then
      return 0
    fi
    sleep 0.15
  done
  pids="$(lsof -ti ":${port}" -sTCP:LISTEN 2>/dev/null || true)"
  for pid in $pids; do
    kill -9 "$pid" 2>/dev/null || true
  done
  sleep 0.2
}

restart_mockoon() {
  stop_port_listeners "$MOCKOON_PORT" "Mockoon BFF"
  MOCKOON_PID=""
  AUTO_MOCKOON=1
  BFF_URL=""
  ensure_mockoon
}

restart_simulator() {
  stop_port_listeners "$SIM_PORT" "Simulator Lab"
  SIM_PID=""
  AUTO_SIM=1
  BFF_URL=""
  ensure_simulator
}

# Outputs lines of: id|name|targetPlatform
# Pass "mobile" to filter to android/ios devices only, or "all" for all supported devices.
list_running_devices() {
  local mode="${1:-mobile}"
  local raw
  raw="$("${FLUTTER_CMD[@]}" devices --machine 2>/dev/null || true)"
  [[ -z "$raw" ]] && return 0

  if command -v python3 >/dev/null 2>&1; then
    python3 -c '
import json, sys
mode = sys.argv[1]
text = sys.stdin.read()
start = text.find("[")
if start == -1:
    sys.exit(0)
try:
    devices = json.loads(text[start:])
except Exception:
    sys.exit(0)
for d in devices:
    if not d.get("isSupported", True):
        continue
    plat = str(d.get("targetPlatform", "")).lower()
    if mode == "mobile" and not (plat.startswith("android") or plat.startswith("ios")):
        continue
    d_id = d.get("id", "")
    d_name = d.get("name", "")
    print(f"{d_id}|{d_name}|{plat}")
' "$mode" <<<"$raw"
  elif command -v jq >/dev/null 2>&1; then
    if [[ "$mode" == "mobile" ]]; then
      printf '%s\n' "$raw" | jq -r '.[] | select(.isSupported != false) | select((.targetPlatform // "" | ascii_downcase) | startswith("android") or startswith("ios")) | "\(.id)|\(.name)|\(.targetPlatform)"' 2>/dev/null || true
    else
      printf '%s\n' "$raw" | jq -r '.[] | select(.isSupported != false) | "\(.id)|\(.name)|\(.targetPlatform)"' 2>/dev/null || true
    fi
  fi
}

device_is_running() {
  local target="$1"
  [[ -z "$target" ]] && return 1
  local line id
  while IFS='|' read -r id _ _; do
    if [[ "$id" == "$target" ]]; then
      return 0
    fi
  done < <(list_running_devices all)
  return 1
}

# Outputs lines of: id|name|platform
# On macOS with xcrun, expands generic apple_ios_simulator into specific iPad/iPhone simulators.
list_available_emulators() {
  local has_simctl=false
  if command -v xcrun >/dev/null 2>&1 && command -v python3 >/dev/null 2>&1; then
    has_simctl=true
  fi

  "${FLUTTER_CMD[@]}" emulators 2>/dev/null | awk -F'•' -v skip_ios="$has_simctl" '
    NF >= 4 {
      id=$1; name=$2; plat=$4;
      gsub(/^[ \t]+|[ \t]+$/, "", id);
      gsub(/^[ \t]+|[ \t]+$/, "", name);
      gsub(/^[ \t]+|[ \t]+$/, "", plat);
      if (id != "" && id != "Id") {
        if (skip_ios == "true" && id == "apple_ios_simulator") next;
        print id "|" name "|" plat
      }
    }
  '

  if [[ "$has_simctl" == true ]]; then
    xcrun simctl list devices available -j 2>/dev/null | python3 -c '
import json, re, sys
try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(0)
devices_by_rt = data.get("devices", {})
ios_rts = [rt for rt in devices_by_rt if "iOS" in rt and devices_by_rt[rt]]
if not ios_rts:
    sys.exit(0)
def rt_key(rt):
    nums = [int(x) for x in re.findall(r"\d+", rt)]
    return nums
latest_rt = sorted(ios_rts, key=rt_key)[-1]
rt_label = latest_rt.split(".")[-1].replace("-", " ")
sims = [d for d in devices_by_rt[latest_rt] if d.get("isAvailable", True)]
# Sort iPads first, then iPhones
sims.sort(key=lambda d: (0 if "ipad" in d.get("name", "").lower() else 1, d.get("name", "")))
for d in sims:
    udid = d.get("udid", "")
    name = d.get("name", "")
    if udid and name:
        print(f"{udid}|{name} ({rt_label})|ios-sim")
'
  fi
}

launch_emulator_and_wait() {
  local emu_id="$1"
  local emu_name="$2"
  local emu_plat="$3"

  local before_ids=""
  local id
  while IFS='|' read -r id _ _; do
    before_ids="${before_ids}|${id}|"
  done < <(list_running_devices mobile)

  echo "Launching '${emu_name}'..."
  if [[ "$emu_plat" == "ios-sim" ]]; then
    xcrun simctl boot "$emu_id" 2>/dev/null || true
    open -a Simulator --args -CurrentDeviceUDID "$emu_id" >/dev/null 2>&1 || open -a Simulator
  else
    "${FLUTTER_CMD[@]}" emulators --launch "$emu_id"
  fi

  echo -n "Waiting for ${emu_name} to boot"
  local attempt new_id new_name new_plat
  for attempt in $(seq 1 45); do
    sleep 2
    echo -n "."
    while IFS='|' read -r new_id new_name new_plat; do
      [[ -z "$new_id" ]] && continue
      if [[ "$emu_plat" == "ios-sim" && "$new_id" == "$emu_id" ]]; then
        echo ""
        echo "Simulator ready: ${new_name} (${new_id})"
        DEVICE="$new_id"
        return 0
      fi
      if [[ "$before_ids" != *"|${new_id}|"* ]]; then
        if [[ "$emu_plat" == "android" && "$new_plat" == android* ]] || \
           [[ "$emu_plat" == "ios" && "$new_plat" == ios* ]] || \
           [[ -z "$emu_plat" ]]; then
          echo ""
          echo "Emulator ready: ${new_name} (${new_id})"
          DEVICE="$new_id"
          return 0
        fi
      fi
    done < <(list_running_devices mobile)
  done

  echo ""
  echo "ERROR: Timed out waiting for '${emu_name}' to appear in 'flutter devices'." >&2
  return 1
}

ensure_device() {
  # If a device is already configured and currently running, use it right away.
  if [[ -n "$DEVICE" ]] && device_is_running "$DEVICE"; then
    return 0
  fi

  if [[ "$DEVICE_EXPLICIT" == true && -n "$DEVICE" ]]; then
    echo "WARNING: Configured device '${DEVICE}' is not currently running."
  fi

  local running_ids=()
  local running_names=()
  local running_plats=()
  local id name plat

  while IFS='|' read -r id name plat; do
    [[ -z "$id" ]] && continue
    running_ids+=("$id")
    running_names+=("$name")
    running_plats+=("$plat")
  done < <(list_running_devices mobile)

  # If no device was explicitly requested and exactly one mobile device is running, auto-select it.
  if [[ "$DEVICE_EXPLICIT" == false && ${#running_ids[@]} -eq 1 ]]; then
    DEVICE="${running_ids[0]}"
    echo "Using running device: ${running_names[0]} (${DEVICE})"
    return 0
  fi

  local emu_ids=()
  local emu_names=()
  local emu_plats=()
  while IFS='|' read -r id name plat; do
    [[ -z "$id" ]] && continue
    emu_ids+=("$id")
    emu_names+=("$name")
    emu_plats+=("$plat")
  done < <(list_available_emulators)

  local total=$(( ${#running_ids[@]} + ${#emu_ids[@]} ))
  if [[ $total -eq 0 ]]; then
    echo "ERROR: No running mobile devices or emulators found." >&2
    echo "   Create an emulator in Android Studio or Xcode, or pass -d <device_id>." >&2
    return 1
  fi

  echo ""
  local idx=1
  if [[ ${#running_ids[@]} -gt 0 ]]; then
    echo "Running devices:"
    for i in "${!running_ids[@]}"; do
      echo "  ${idx}) ${running_names[$i]} (${running_ids[$i]}) [${running_plats[$i]}]"
      idx=$((idx + 1))
    done
  fi

  if [[ ${#emu_ids[@]} -gt 0 ]]; then
    if [[ ${#running_ids[@]} -eq 0 ]]; then
      echo "No running mobile device found. Select an emulator to launch:"
    else
      echo "Or launch an emulator:"
    fi
    for i in "${!emu_ids[@]}"; do
      echo "  ${idx}) ${emu_names[$i]} (${emu_ids[$i]}) [${emu_plats[$i]}]"
      idx=$((idx + 1))
    done
  fi
  echo "  0) Cancel"
  echo ""

  local pick
  while true; do
    read -r -p "Select device/emulator [1-${total}]: " pick
    if [[ "$pick" == "0" || "$pick" == "q" || "$pick" == "Q" ]]; then
      echo "Cancelled."
      return 1
    fi
    if [[ "$pick" =~ ^[0-9]+$ ]] && (( pick >= 1 && pick <= total )); then
      break
    fi
    echo "Invalid selection. Enter a number from 0 to ${total}."
  done

  if (( pick <= ${#running_ids[@]} )); then
    local r_idx=$((pick - 1))
    DEVICE="${running_ids[$r_idx]}"
    echo "Selected running device: ${running_names[$r_idx]} (${DEVICE})"
    return 0
  else
    local e_idx=$((pick - ${#running_ids[@]} - 1))
    launch_emulator_and_wait "${emu_ids[$e_idx]}" "${emu_names[$e_idx]}" "${emu_plats[$e_idx]}"
    return $?
  fi
}

ensure_mockoon() {
  # Skip auto-start if user explicitly passed a custom --bff-url.
  if [[ -n "$BFF_URL" ]]; then
    return 0
  fi

  if is_port_listening "$MOCKOON_PORT"; then
    echo "Mockoon BFF already listening on port ${MOCKOON_PORT}"
    return 0
  fi

  if [[ "$AUTO_MOCKOON" != "1" ]]; then
    echo ""
    echo "WARNING: Mockoon is not listening on port ${MOCKOON_PORT} (--no-mockoon enabled)."
    echo "   Start Mockoon with ${MOCKOON_DATA} so operators & catalog load."
    echo ""
    return 0
  fi

  if [[ ! -f "$MOCKOON_DATA" ]]; then
    echo "WARNING: Mockoon data file not found at ${MOCKOON_DATA}; skipping auto-start."
    return 0
  fi

  local mockoon_cmd=()
  if command -v mockoon-cli >/dev/null 2>&1; then
    mockoon_cmd=(mockoon-cli)
  elif command -v npx >/dev/null 2>&1; then
    mockoon_cmd=(npx --yes @mockoon/cli)
  else
    echo ""
    echo "WARNING: Mockoon is not listening on port ${MOCKOON_PORT}, and neither 'mockoon-cli' nor 'npx' was found."
    echo "   Start Mockoon Desktop manually with ${MOCKOON_DATA} (or install Node.js / @mockoon/cli)."
    echo ""
    return 0
  fi

  local log_file="/tmp/pos_mockoon_${MOCKOON_PORT}.log"
  echo -n "Starting Mockoon BFF on port ${MOCKOON_PORT} (log: ${log_file})"
  "${mockoon_cmd[@]}" start --data "$MOCKOON_DATA" --port "$MOCKOON_PORT" --hostname 0.0.0.0 >"$log_file" 2>&1 &
  MOCKOON_PID=$!

  local attempt
  for attempt in $(seq 1 120); do
    if is_port_listening "$MOCKOON_PORT"; then
      echo ""
      echo "Mockoon BFF started automatically on port ${MOCKOON_PORT} (PID ${MOCKOON_PID})"
      return 0
    fi
    if ! kill -0 "$MOCKOON_PID" 2>/dev/null; then
      echo ""
      echo "ERROR: Mockoon CLI exited unexpectedly. Last log lines:" >&2
      tail -n 20 "$log_file" >&2 || true
      MOCKOON_PID=""
      return 1
    fi
    sleep 0.5
    if (( attempt % 4 == 0 )); then
      echo -n "."
    fi
  done

  echo ""
  echo "ERROR: Timed out waiting for Mockoon BFF on port ${MOCKOON_PORT} (see ${log_file})." >&2
  return 1
}

e2e_stores_for() {
  local store
  store="$(sed -n "s/.*requireStore('\([a-z]*\)').*/\1/p" "$1" | head -n 1)"
  if [[ -n "$store" ]]; then
    echo "$store"
  else
    basename -a lib/tenants/*/
  fi
}

run_e2e_tests() {
  ensure_device || return 1
  ensure_mockoon || return 1
  ensure_simulator || return 1
  local url hal_url env_path file store matched=0
  local failed=()
  url="$(resolve_bff_url)"
  hal_url="$(resolve_hardware_sim_url)"
  env_path="$(resolve_env_file local)"
  local define_args=()
  [[ -n "$env_path" ]] && define_args+=(--dart-define-from-file="$env_path")
  define_args+=(--dart-define="BFF_BASE_URL=${url}")
  [[ -n "$hal_url" ]] && define_args+=(--dart-define="HARDWARE_SIM_URL=${hal_url}")
  for file in test_e2e/*"${E2E_ONLY}"*_test.dart; do
    [[ -f "$file" ]] || continue
    for store in $(e2e_stores_for "$file"); do
      matched=$((matched + 1))
      echo "Running ${file} on ${DEVICE} (store: ${store}, BFF: ${url})"
      "${FLUTTER_CMD[@]}" drive --driver=test_e2e/device_driver.dart --target="$file" \
        -d "$DEVICE" "${define_args[@]}" \
        --dart-define="TENANT_ID=${store}" "$@" || failed+=("${file} (${store})")
    done
  done
  if [[ "$matched" == "0" ]]; then
    echo "ERROR: No E2E test matches '${E2E_ONLY}'." >&2
    return 1
  fi
  if [[ ${#failed[@]} -gt 0 ]]; then
    printf 'FAILED: %s\n' "${failed[@]}" >&2
    return 1
  fi
  echo "All ${matched} E2E runs passed"
}

run_action() {
  local cmd="$1"
  local url

  case "$cmd" in
    staging)
      ensure_device || return 1
      ensure_mockoon || return 1
      ensure_simulator || return 1
      local env_path
      env_path="$(resolve_env_file local)"
      local env_tenant
      env_tenant="$(resolve_env_tenant "$env_path")" || return 1
      local define_args=()
      [[ -n "$env_path" ]] && define_args+=(--dart-define-from-file="$env_path")
      if [[ -n "$BFF_URL" || "$DEVICE" == emulator-* ]]; then
        url="$(resolve_bff_url)"
        local hal_url
        hal_url="$(resolve_hardware_sim_url)"
        define_args+=(--dart-define="BFF_BASE_URL=${url}")
        [[ -n "$hal_url" ]] && define_args+=(--dart-define="HARDWARE_SIM_URL=${hal_url}")
      fi
      echo "Running Staging App on ${DEVICE} (tenant: ${env_tenant}, env: ${env_path:-none}, Demo PIN: 123456)"
      "${FLUTTER_CMD[@]}" run -t lib/main_staging.dart -d "$DEVICE" "${define_args[@]}"
      ;;
    staging-no-chaos)
      ensure_device || return 1
      ensure_mockoon || return 1
      ensure_simulator || return 1
      local env_path
      env_path="$(resolve_env_file local)"
      local env_tenant
      env_tenant="$(resolve_env_tenant "$env_path")" || return 1
      local define_args=()
      [[ -n "$env_path" ]] && define_args+=(--dart-define-from-file="$env_path")
      if [[ -n "$BFF_URL" || "$DEVICE" == emulator-* ]]; then
        url="$(resolve_bff_url)"
        local hal_url
        hal_url="$(resolve_hardware_sim_url)"
        define_args+=(--dart-define="BFF_BASE_URL=${url}")
        [[ -n "$hal_url" ]] && define_args+=(--dart-define="HARDWARE_SIM_URL=${hal_url}")
      fi
      define_args+=(--dart-define=ENABLE_CHAOS=false)
      echo "Running Staging App (No Chaos) on ${DEVICE} (tenant: ${env_tenant}, env: ${env_path:-none})"
      "${FLUTTER_CMD[@]}" run -t lib/main_staging.dart -d "$DEVICE" "${define_args[@]}"
      ;;
    simulator)
      ensure_mockoon || return 1
      echo "Starting POS Simulator Lab at http://localhost:${SIM_PORT} (Mockoon: :${MOCKOON_PORT})"
      node "$SIM_SCRIPT" --port "$SIM_PORT" --mockoon "http://127.0.0.1:${MOCKOON_PORT}"
      ;;
    restart-mockoon)
      DETACH_ON_EXIT=1
      restart_mockoon || return 1
      ;;
    restart-sim|restart-html)
      DETACH_ON_EXIT=1
      restart_simulator || return 1
      ;;
    restart-all)
      DETACH_ON_EXIT=1
      restart_mockoon || return 1
      restart_simulator || return 1
      ;;
    prod)
      ensure_device || return 1
      local env_path
      env_path="$(resolve_env_file prod)"
      local env_tenant
      env_tenant="$(resolve_env_tenant "$env_path")" || return 1
      local define_args=()
      [[ -n "$env_path" ]] && define_args+=(--dart-define-from-file="$env_path")
      define_args+=(--dart-define=ENABLE_CHAOS=false)
      echo "Running Production App on ${DEVICE} (tenant: ${env_tenant}, env: ${env_path:-none})"
      "${FLUTTER_CMD[@]}" run -t lib/main_production.dart -d "$DEVICE" "${define_args[@]}"
      ;;
    demo)
      run_e2e_tests --dart-define=HUMAN_REVIEW=true --dart-define="REVIEW_STEP_MS=${STEP_MS}" || return 1
      ;;
    e2e)
      run_e2e_tests || return 1
      ;;
    test)
      echo "Running flutter analyze & flutter test"
      "${FLUTTER_CMD[@]}" analyze
      "${FLUTTER_CMD[@]}" test
      ;;
    tier1)
      echo "Running Tier 1 Gate (changed files)"
      "${DART_CMD[@]}" run verifications/tier1/run_tier1_local.dart --aspect=changed
      ;;
    tier1-strict)
      echo "Running Tier 1 Full Strict Gate"
      "${DART_CMD[@]}" run verifications/tier1/run_tier1_local.dart --strict
      ;;
    self-test)
      echo "Running Tier 1 Self-Test"
      "${DART_CMD[@]}" run verifications/tier1/verify_self_test.dart
      ;;
    install-hooks)
      git config core.hooksPath tools/hooks
      echo "Installed: git push now runs the Tier 1 gate first"
      ;;
    golden)
      echo "Running Tier 2 Visual Golden Audit"
      "${DART_CMD[@]}" run verifications/tier2/golden_audit_runner.dart
      ;;
    build-apk)
      local env_path
      env_path="$(resolve_env_file prod)"
      local env_tenant
      env_tenant="$(resolve_env_tenant "$env_path")" || return 1
      local define_args=()
      [[ -n "$env_path" ]] && define_args+=(--dart-define-from-file="$env_path")
      echo "Building Production Release APK + Chaos-Strip Audit (tenant: ${env_tenant}, env: ${env_path:-none})"
      "${FLUTTER_CMD[@]}" build apk --release -t lib/main_production.dart \
        "${define_args[@]}" \
        --dart-define=ENABLE_CHAOS=false
      "${DART_CMD[@]}" run verifications/tier2/verify_prod_chaos_stripped.dart \
        --apk=build/app/outputs/flutter-apk/app-release.apk
      ;;
    tenants)
      list_tenants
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

resolve_env_tenant() {
  local file="$1"
  if [[ -n "$file" && -f "$file" ]]; then
    local val
    val="$(grep -E '^TENANT_ID=' "$file" | tail -n 1 | cut -d'=' -f2- | tr -d '[:space:]')"
    if [[ -n "$val" ]]; then
      echo "$val"
      return
    fi
  fi
  echo "ERROR: TENANT_ID is not set in ${file:-any env file}. Add TENANT_ID=<tenant> before running." >&2
  return 1
}

list_tenants() {
  local active
  active="$(resolve_env_tenant "$(resolve_env_file local)" 2>/dev/null)" || active=""
  echo "Available tenants:"
  local found=0
  local file dir_name
  for file in lib/tenants/*/*_profile.dart; do
    [[ -f "$file" ]] || continue
    dir_name="$(basename "$(dirname "$file")")"
    if [[ "$dir_name" == "$active" ]]; then
      echo "  * ${dir_name} (active in env)"
    else
      echo "    ${dir_name}"
    fi
    found=1
  done
  if [[ "$found" == "0" ]]; then
    echo "  (none found under lib/tenants/*/*_profile.dart)"
  fi
}

change_settings() {
  local env_path
  env_path="$(resolve_env_file local)"
  local env_tenant
  env_tenant="$(resolve_env_tenant "$env_path" 2>/dev/null)" || env_tenant="not set"
  echo ""
  echo "Current settings:"
  echo "  Device:       ${DEVICE:-auto}"
  echo "  Env file:     ${env_path:-none} (TENANT_ID=${env_tenant})"
  echo "  Mockoon port: ${MOCKOON_PORT}"
  echo "  Demo pause:   ${STEP_MS}ms"
  echo ""
  list_tenants
  echo ""
  "${FLUTTER_CMD[@]}" devices || true
  echo ""
  read -r -p "Device ID [${DEVICE:-auto}] (type 'auto' to reset): " input_device
  if [[ "$input_device" == "auto" ]]; then
    DEVICE=""
    DEVICE_EXPLICIT=false
  elif [[ -n "$input_device" ]]; then
    DEVICE="$input_device"
    DEVICE_EXPLICIT=true
  fi
  read -r -p "Env file [${env_path:-.env.local}]: " input_env
  [[ -n "$input_env" ]] && ENV_FILE="$input_env"
  read -r -p "Mockoon port [${MOCKOON_PORT}]: " input_port
  [[ -n "$input_port" ]] && MOCKOON_PORT="$input_port"
  read -r -p "Demo pause ms [${STEP_MS}]: " input_step
  [[ -n "$input_step" ]] && STEP_MS="$input_step"
}

show_menu() {
  while true; do
    local url
    url="$(resolve_bff_url)"
    local mockoon_status="auto-start"
    if is_port_listening "$MOCKOON_PORT"; then
      mockoon_status="running"
    elif [[ "$AUTO_MOCKOON" != "1" ]]; then
      mockoon_status="manual"
    fi
    local sim_status="auto-start"
    if is_port_listening "$SIM_PORT"; then
      sim_status="running"
    elif [[ "$AUTO_SIM" != "1" ]]; then
      sim_status="manual"
    fi
    echo ""
    echo "============================================================"
    echo "  POS Runner"
    echo "  Device: ${DEVICE:-auto} | Env: $(resolve_env_file local) (TENANT_ID=$(resolve_env_tenant "$(resolve_env_file local)" 2>/dev/null || echo "not set")) | Mockoon: ${mockoon_status} (:${MOCKOON_PORT}) | Sim: ${sim_status} (:${SIM_PORT})"
    echo "  Demo PIN: 123456"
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
    echo "   14) Change Device / Env File / Port / Demo Pacing"
    echo ""
    echo "  SERVICES (HOT RESTART)"
    echo "   15) Restart Mockoon BFF (:${MOCKOON_PORT})"
    echo "   16) Restart Simulator / HTML Lab (:${SIM_PORT})"
    echo "   17) Restart Both (Mockoon + Simulator)"
    echo "    0) Exit"
    echo "============================================================"
    read -r -p "Select an option [0-17]: " choice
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
      15) restart_mockoon || true ;;
      16) restart_simulator || true ;;
      17) restart_mockoon && restart_simulator || true ;;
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
