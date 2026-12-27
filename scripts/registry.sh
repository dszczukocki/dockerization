#!/usr/bin/env bash
# Starts/stops the local registry used by steps 09 and 11.
# Runs on port 5001 (5000 is taken by AirPlay on modern macOS).
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

case "${1:-}" in
  up)
    if docker ps --format '{{.Names}}' | grep -q "^${REGISTRY_NAME}$"; then
      echo "Registry already running at localhost:${REGISTRY_PORT}"
      exit 0
    fi
    docker run -d --rm \
      --name "$REGISTRY_NAME" \
      --label "$LABEL" \
      -p "${REGISTRY_PORT}:5000" \
      -v "${REGISTRY_VOLUME}:/var/lib/registry" \
      registry:2
    echo "Registry running at localhost:${REGISTRY_PORT} (data in volume ${REGISTRY_VOLUME})"
    ;;
  down)
    docker stop "$REGISTRY_NAME" 2>/dev/null || true
    echo "Registry stopped (volume ${REGISTRY_VOLUME} kept; 'make clean' removes it)"
    ;;
  *)
    echo "usage: $0 up|down" >&2
    exit 1
    ;;
esac
