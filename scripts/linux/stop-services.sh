#!/bin/bash
# Stop EasyBake services (pass --embedded when called from another script)
set -e

EMBEDDED=false
for arg in "$@"; do
  case "$arg" in
    --embedded) EMBEDDED=true ;;
  esac
done

if [ "$EMBEDDED" = false ]; then
  echo "Stopping EasyBake backend services..."
else
  echo "  • Stopping backend containers..."
fi

cd "$(dirname "$0")/../.."
docker compose down
echo "  ✓ Backend services stopped."
