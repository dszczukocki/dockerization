#!/usr/bin/env bash
# Creates/removes the dedicated buildx builder used by the multi-arch (08)
# and SBOM/provenance (11) demos. The default Docker builder can't attach
# attestations or assemble multi-platform images unless the daemon uses the
# containerd image store — a container-driver builder can, with no changes
# to your Docker settings. It uses host networking so builds can resolve
# DNS and reach the local registry's published port; cleanup.sh removes it.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

case "${1:-}" in
  ensure)
    # Start the registry first: it can be gone (e.g. after a Docker restart)
    # while the builder still exists.
    bash "$(dirname "${BASH_SOURCE[0]}")/registry.sh" up
    if docker buildx inspect "$BUILDER_NAME" >/dev/null 2>&1; then
      echo "builder ${BUILDER_NAME} already exists"
      exit 0
    fi
    docker buildx create \
      --name "$BUILDER_NAME" \
      --driver docker-container \
      --driver-opt network=host \
      --config "$(dirname "${BASH_SOURCE[0]}")/buildkitd.toml" \
      --bootstrap
    echo "builder ${BUILDER_NAME} ready"
    ;;
  rm)
    docker buildx rm -f "$BUILDER_NAME" 2>/dev/null || true
    ;;
  *)
    echo "usage: $0 ensure|rm" >&2
    exit 1
    ;;
esac
