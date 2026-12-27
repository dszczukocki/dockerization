#!/usr/bin/env bash
# Removes everything this tutorial created, and proves it.
#
#   scripts/cleanup.sh          remove tutorial containers, images, volumes, junk files
#   scripts/cleanup.sh --all    also remove the public base/tool images the tutorial pulled
#   scripts/cleanup.sh -y       don't ask before pruning the build cache
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

ALL=0
YES=0
for arg in "$@"; do
  case "$arg" in
    -a|--all) ALL=1 ;;
    -y|--yes) YES=1 ;;
    *) echo "usage: $0 [--all] [-y]" >&2; exit 1 ;;
  esac
done

echo "--- compose stack (step 15)"
# down -v removes its containers, network, and the dockerization_dbdata volume.
docker compose -f "$REPO_ROOT/steps/15-compose/compose.yaml" down -v --remove-orphans 2>/dev/null \
  && echo "compose stack down" || echo "compose stack not up"

echo "--- buildx builder"
docker buildx rm -f "$BUILDER_NAME" 2>/dev/null && echo "removed $BUILDER_NAME" || echo "$BUILDER_NAME not present"

echo "--- containers (label ${LABEL})"
containers=$(docker ps -aq --filter "label=${LABEL}")
if [ -n "$containers" ]; then
  docker rm -f $containers
else
  echo "none"
fi

echo "--- tutorial images (${IMAGE_REPO}, localhost:${REGISTRY_PORT}/*)"
# repeated tag/push cycles (steps 09, 14) can leave a repo:<none> entry for
# the digest a tag used to point at; that's not a removable reference —
# the "untagged leftovers" pass below catches it by label instead.
images=$(docker images --format '{{.Repository}}:{{.Tag}}' \
  | grep -E "^(${IMAGE_REPO}|localhost:${REGISTRY_PORT}/)" \
  | grep -v ':<none>$' || true)
if [ -n "$images" ]; then
  docker rmi -f $images
else
  echo "none"
fi
# untagged leftovers that still carry our label (e.g. replaced builds)
dangling=$(docker images -q --filter "label=${LABEL}" | sort -u)
[ -n "$dangling" ] && docker rmi -f $dangling 2>/dev/null || true

echo "--- volumes"
for vol in "$REGISTRY_VOLUME" "$TRIVY_CACHE_VOLUME" "$COSIGN_KEY_VOLUME"; do
  docker volume rm "$vol" 2>/dev/null && echo "removed $vol" || echo "$vol not present"
done

echo "--- networks (label ${LABEL})"
# compose's own network goes with `down -v` above; this catches any network a
# learner created while poking at step 15's networking section.
networks=$(docker network ls -q --filter "label=${LABEL}")
if [ -n "$networks" ]; then
  docker network rm $networks
else
  echo "none"
fi

echo "--- generated files in the repo"
for lang_dir in "$REPO_ROOT"/apps/*/; do
  rm -rfv "${lang_dir}junk" 2>/dev/null || true
  rm -fv "${lang_dir}.dockerignore" 2>/dev/null || true
done

if [ "$ALL" -eq 1 ]; then
  echo "--- base/tool images pulled by the tutorial (--all)"
  base_images=(
    "maven:3.9-eclipse-temurin-25"
    "eclipse-temurin:25-jre"
    "eclipse-temurin:25-jre-alpine"
    "eclipse-temurin:25-alpine"
    "gcr.io/distroless/java25-debian13:nonroot"
    "dhi.io/eclipse-temurin:25-alpine"
    "node:24"
    "node:24-slim"
    "node:24-alpine"
    "gcr.io/distroless/nodejs24-debian13:nonroot"
    "alpine:3.23"
    "postgres:18-alpine"
    "registry:2"
    "aquasec/trivy:0.77.0"
    "aquasec/trivy:latest"          # pulled by older versions of scan.sh
    "hadolint/hadolint"
    "cgr.dev/chainguard/cosign:latest"
    "moby/buildkit:buildx-stable-1"
    "nicolaka/netshoot"
  )
  for img in "${base_images[@]}"; do
    docker rmi "$img" 2>/dev/null && echo "removed $img" || true
  done
fi

echo "--- build cache"
if [ "$YES" -eq 1 ]; then
  docker builder prune -f
else
  read -r -p "Prune the Docker build cache too? [y/N] " answer
  case "$answer" in
    y|Y) docker builder prune -f ;;
    *) echo "kept (run 'docker builder prune' yourself if you want it gone)" ;;
  esac
fi

echo
echo "=== proof: nothing left behind ==="
echo "containers with label ${LABEL}:"
docker ps -a --filter "label=${LABEL}" --format '  {{.Names}}' | grep . || echo "  (none)"
echo "images with label ${LABEL}:"
docker images --filter "label=${LABEL}" --format '  {{.Repository}}:{{.Tag}}' | grep . || echo "  (none)"
echo "tutorial volumes:"
docker volume ls --format '{{.Name}}' | grep '^dockerization-' | sed 's/^/  /' || echo "  (none)"
