#!/bin/bash
set -euo pipefail

# Colors
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RED='\033[0;31m'
GRAY='\033[0;37m'
DARK_GRAY='\033[0;90m'
WHITE='\033[1;37m'
NC='\033[0m'

write_banner() {
  local title="$1"
  echo ""
  echo -e "${CYAN}========================================${NC}"
  echo -e "${CYAN}  ${title}${NC}"
  echo -e "${CYAN}========================================${NC}"
}

write_section() {
  local title="$1"
  echo ""
  echo -e "${CYAN}${title}${NC}"
}

write_info() {
  local label="$1"
  local value="$2"
  local color="${3:-$WHITE}"
  printf "  ${GRAY}• %-14s: ${NC}${color}%s${NC}\n" "$label" "$value"
}

write_fail() {
  local message="$1"
  local hint="${2:-}"
  echo ""
  echo -e "  ${RED}✗ ${message}${NC}"
  if [ -n "$hint" ]; then
    echo -e "    ${DARK_GRAY}${hint}${NC}"
  fi
}

BUILD=false
FLUTTER_ARGS=()

for arg in "$@"; do
  if [ "$arg" = "--build" ] && [ "$BUILD" = false ]; then
    BUILD=true
  else
    FLUTTER_ARGS+=("$arg")
  fi
done

# Read app secret from environment so this script is safe to commit.
INTERNAL_APP_SECRET="${INTERNAL_APP_SECRET:-}"
if [ -z "${INTERNAL_APP_SECRET// /}" ]; then
  write_fail "INTERNAL_APP_SECRET is not set in the environment." "Set it first, e.g.: export INTERNAL_APP_SECRET='your-secret'"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MOBILE_APP_PATH="$REPO_ROOT/apps/easy_bake_mobile"
START_SERVICES_SCRIPT="$REPO_ROOT/scripts/linux/start-services.sh"
STOP_SERVICES_SCRIPT="$REPO_ROOT/scripts/linux/stop-services.sh"

if [ ! -d "$MOBILE_APP_PATH" ]; then
  write_fail "Could not find Flutter app at path: $MOBILE_APP_PATH"
  exit 1
fi

if [ ! -f "$START_SERVICES_SCRIPT" ]; then
  write_fail "Could not find services startup script at path: $START_SERVICES_SCRIPT"
  exit 1
fi

if [ ! -f "$STOP_SERVICES_SCRIPT" ]; then
  write_fail "Could not find services shutdown script at path: $STOP_SERVICES_SCRIPT"
  exit 1
fi

CLEANUP_DONE=false

cleanup() {
  if [ "$CLEANUP_DONE" = true ]; then
    return
  fi
  CLEANUP_DONE=true
  write_section "[Cleanup]"
  if ! bash "$STOP_SERVICES_SCRIPT" --embedded; then
    echo -e "  ${YELLOW}! Cleanup exited with non-zero status${NC}"
  fi
}

on_interrupt() {
  echo ""
  echo -e "  ${YELLOW}! Interrupted by user. Cleaning up...${NC}"
  cleanup
  exit 130
}

trap on_interrupt INT TERM
trap cleanup EXIT

write_banner "EasyBake - Local Development"

write_section "[1/3] Backend Services"
if [ "$BUILD" = true ]; then
  bash "$START_SERVICES_SCRIPT" --build --embedded
else
  bash "$START_SERVICES_SCRIPT" --embedded
fi

# Resolve active local IP address dynamically to prevent stale hardcoded IPs.
LOCAL_IP=""
if command -v ip >/dev/null 2>&1; then
  LOCAL_IP="$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}' || true)"
fi
if [ -z "$LOCAL_IP" ] && command -v hostname >/dev/null 2>&1; then
  LOCAL_IP="$(hostname -I 2>/dev/null | tr ' ' '\n' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' | grep -vE '^(127\.|172\.|169\.254\.)' | head -n 1 || true)"
fi
if [ -z "$LOCAL_IP" ] && command -v ipconfig >/dev/null 2>&1; then
  LOCAL_IP="$(ipconfig getifaddr en0 2>/dev/null || true)"
fi

IP_SOURCE="auto-detected"
if [ -z "$LOCAL_IP" ]; then
  LOCAL_IP="10.231.1.140"
  IP_SOURCE="fallback"
fi

API_BASE_URL="http://${LOCAL_IP}:4000"
CHAT_BASE_URL="http://${LOCAL_IP}:4001"

write_section "[2/3] Network Configuration"
write_info "Local Host IP" "$LOCAL_IP ($IP_SOURCE)"
write_info "Recipe API" "$API_BASE_URL"
write_info "Chat Service" "$CHAT_BASE_URL"

write_section "[3/3] Flutter App"
write_info "Mode" "Local (DEV_MODE=true)" "$GREEN"
if [ ${#FLUTTER_ARGS[@]} -gt 0 ]; then
  write_info "Flutter Args" "${FLUTTER_ARGS[*]}"
fi
echo -e "  ${GRAY}• Launching flutter run...${NC}"
echo -e "${DARK_GRAY}----------------------------------------${NC}"

cd "$MOBILE_APP_PATH"
set +e
flutter run \
  --dart-define "INTERNAL_APP_SECRET=$INTERNAL_APP_SECRET" \
  --dart-define "DEV_MODE=true" \
  --dart-define "LOCAL_API_BASE_URL=$API_BASE_URL" \
  --dart-define "LOCAL_CHAT_BASE_URL=$CHAT_BASE_URL" \
  "${FLUTTER_ARGS[@]}"
FLUTTER_EXIT_CODE=$?
set -e

exit "$FLUTTER_EXIT_CODE"
