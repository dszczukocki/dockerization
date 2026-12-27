#!/usr/bin/env bash
# Verifies the host has everything the tutorial needs. That list is short on
# purpose: Docker and bash. No JDK, no Maven — all compilation happens in
# containers (that is lesson 04).
set -euo pipefail

fail=0

check() {
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then
    echo "ok    $name"
  else
    echo "MISS  $name"
    fail=1
  fi
}

check "docker CLI installed"        docker --version
check "docker daemon running"       docker info
check "buildx available"            docker buildx version
check "make available"              make --version

if [ "$fail" -ne 0 ]; then
  echo
  echo "Fix the items marked MISS above (usually: install/start Docker Desktop)."
  exit 1
fi
echo
echo "All good. Start with: make 01"
