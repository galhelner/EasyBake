#!/bin/bash
set -euo pipefail

# Colors
CYAN='\033[0;36m'
GREEN='\033[0;32m'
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

# Read app secret from environment so this script is safe to commit.
INTERNAL_APP_SECRET="${INTERNAL_APP_SECRET:-}"
if [ -z "${INTERNAL_APP_SECRET// /}" ]; then
  write_fail "INTERNAL_APP_SECRET is not set in the environment." "Set it first, e.g.: export INTERNAL_APP_SECRET='your-secret'"
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
MOBILE_APP_PATH="$REPO_ROOT/apps/easy_bake_mobile"

if [ ! -d "$MOBILE_APP_PATH" ]; then
  write_fail "Could not find Flutter app at path: $MOBILE_APP_PATH"
  exit 1
fi

write_banner "EasyBake - Cloud Development"
echo ""
echo -e "${CYAN}[1/1] Flutter App${NC}"
write_info "Mode" "Cloud (Azure)" "$GREEN"
if [ $# -gt 0 ]; then
  write_info "Flutter Args" "$*"
fi
echo -e "  ${GRAY}• Launching flutter run...${NC}"
echo -e "${DARK_GRAY}----------------------------------------${NC}"

cd "$MOBILE_APP_PATH"
set +e
flutter run --dart-define "INTERNAL_APP_SECRET=$INTERNAL_APP_SECRET" "$@"
FLUTTER_EXIT_CODE=$?
set -e

exit "$FLUTTER_EXIT_CODE"
