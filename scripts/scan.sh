#!/usr/bin/env bash
# Scans one or more local images with Trivy. Trivy itself runs as a container —
# nothing is installed on the host. The vulnerability DB is cached in a named
# volume so repeat scans are fast (cleanup.sh removes it).
#
#   scripts/scan.sh dockerization/app:01-java dockerization/app:final-java
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

# Pinned on purpose: Docker Hub aquasec/trivy 0.69.5 and 0.69.6 were malicious
# (CVE-2026-33634, March 2026) and this container gets the Docker socket.
# Bump deliberately, and update the --all list in cleanup.sh too.
TRIVY_IMAGE="aquasec/trivy:0.77.0"

[ $# -ge 1 ] || { echo "usage: $0 <image> [image...]" >&2; exit 1; }

for image in "$@"; do
  echo
  echo "=== ${image} (HIGH and CRITICAL only) ==="
  docker run --rm \
    --label "$LABEL" \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "${TRIVY_CACHE_VOLUME}:/root/.cache" \
    "$TRIVY_IMAGE" image \
    --disable-telemetry \
    --severity HIGH,CRITICAL \
    --scanners vuln \
    --format table \
    "$image"
done
