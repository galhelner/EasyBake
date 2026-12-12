#!/bin/bash
# Start EasyBake services in detached mode (pass --build to force image rebuilds, --embedded when called from another script)
set -e

BUILD=false
EMBEDDED=false

for arg in "$@"; do
  case "$arg" in
    --build) BUILD=true ;;
    --embedded) EMBEDDED=true ;;
  esac
done

if [ "$EMBEDDED" = false ]; then
  echo "Starting EasyBake backend services..."
fi

export DOCKER_BUILDKIT=1
export COMPOSE_DOCKER_CLI_BUILD=1

cd "$(dirname "$0")/../.."
if [ "$BUILD" = true ]; then
  echo "  • Building and starting all containers..."
  docker compose up -d --build
else
  echo "  • Starting containers..."
  docker compose up -d
fi

if [ "$EMBEDDED" = true ]; then
  echo "  ✓ Backend services are running."
else
  echo "  ✓ Services started. Run 'docker compose ps' to check status."
fi
