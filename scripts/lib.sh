#!/usr/bin/env bash
# Shared helpers for the tutorial. Everything we create carries the label
# tutorial=dockerization so cleanup.sh can find and remove it.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LABEL="tutorial=dockerization"
IMAGE_REPO="dockerization/app"
REGISTRY_NAME="dockerization-registry"
REGISTRY_VOLUME="dockerization-registry-data"
REGISTRY_PORT=5001
TRIVY_CACHE_VOLUME="dockerization-trivy-cache"
COSIGN_KEY_VOLUME="dockerization-cosign-keys"
BUILDER_NAME="dockerization-builder"

step_dir() {
  case "$1" in
    01) echo "01-naive" ;;
    02) echo "02-build-context" ;;
    03) echo "03-layer-caching" ;;
    04) echo "04-multi-stage" ;;
    05) echo "05-slim-runtime" ;;
    06) echo "06-security" ;;
    07) echo "07-runtime-contract" ;;
    08) echo "08-buildkit" ;;
    09) echo "09-tag-push-pull" ;;
    10) echo "10-scanning" ;;
    11) echo "11-sbom-provenance" ;;
    12) echo "12-linting" ;;
    13) echo "13-capabilities" ;;
    14) echo "14-signing" ;;
    15) echo "15-compose" ;;
    16) echo "16-readonly" ;;
    17) echo "17-provenance-labels" ;;
    18) echo "18-ci" ;;
    19) echo "19-test-stage" ;;
    20) echo "20-oom" ;;
    21) echo "21-registry-cache" ;;
    22) echo "22-debug-shell-less" ;;
    final) echo "" ;;
    *) echo "unknown step: $1" >&2; return 1 ;;
  esac
}

# build_step_variants <step> <lang>
# Builds the step's main Dockerfile plus every Dockerfile.<suffix> variant
# next to it (used by step 05, whose variant set differs per language).
build_step_variants() {
  local step="$1" lang="$2"
  local dir="${REPO_ROOT}/steps/$(step_dir "$step")/${lang}"
  build_step "$step" "$lang"
  local df
  for df in "$dir"/Dockerfile.*; do
    [ -e "$df" ] || continue
    build_step "$step" "$lang" "${df##*Dockerfile.}"
  done
}

# build_step <step> <lang> [suffix] [extra docker build args...]
# Builds steps/<dir>/<lang>/Dockerfile[.<suffix>] with context apps/<lang>,
# tags it dockerization/app:<step>-<lang>[-<suffix>] and prints time + size.
build_step() {
  local step="$1" lang="$2" suffix="${3:-}"
  shift 2; [ $# -gt 0 ] && shift

  local dockerfile tag
  if [ "$step" = "final" ]; then
    dockerfile="${REPO_ROOT}/final/${lang}/Dockerfile"
    tag="${IMAGE_REPO}:final-${lang}"
  else
    dockerfile="${REPO_ROOT}/steps/$(step_dir "$step")/${lang}/Dockerfile"
    tag="${IMAGE_REPO}:${step}-${lang}"
  fi
  if [ -n "$suffix" ]; then
    dockerfile="${dockerfile}.${suffix}"
    tag="${tag}-${suffix}"
  fi

  echo "==> docker build -t ${tag} -f ${dockerfile#"$REPO_ROOT"/} apps/${lang} $*"
  local start=$SECONDS
  docker build --label "$LABEL" -t "$tag" -f "$dockerfile" "$@" "${REPO_ROOT}/apps/${lang}"
  local secs=$((SECONDS - start))
  local size
  size=$(docker image inspect --format '{{.Size}}' "$tag" | awk '{printf "%.0f MB", $1/1024/1024}')
  echo "==> built ${tag} in ${secs}s, size ${size}"
}
