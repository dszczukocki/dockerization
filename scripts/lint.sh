#!/usr/bin/env bash
# Lints Dockerfiles with hadolint, running as a container — nothing
# installed on the host. hadolint exits non-zero when it finds issues, so
# each file is linted independently; this script always exits 0 (it's a
# report to read, not a gate).
#
#   scripts/lint.sh steps/01-naive/java/Dockerfile final/java/Dockerfile
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[ $# -ge 1 ] || { echo "usage: $0 <dockerfile> [dockerfile...]" >&2; exit 1; }

for dockerfile in "$@"; do
  echo
  echo "=== ${dockerfile} ==="
  docker run --rm -i --label "$LABEL" hadolint/hadolint < "$dockerfile" || true
done
