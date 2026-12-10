#!/bin/bash
# Start EasyBake services in detached mode (pass --build to force image rebuilds)
set -e

echo "Starting EasyBake services..."
export DOCKER_BUILDKIT=1
export COMPOSE_DOCKER_CLI_BUILD=1

cd "$(dirname "$0")/../.."
if [ "${1:-}" = "--build" ]; then
  docker compose up -d --build
else
  docker compose up -d
fi
echo "Services started. Run 'docker compose ps' to check status."
