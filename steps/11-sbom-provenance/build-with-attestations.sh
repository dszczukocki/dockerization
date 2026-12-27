#!/usr/bin/env bash
# Builds the final image with an SBOM and provenance attached, pushes it to
# the local registry, and shows what got attached. Uses the tutorial's
# dedicated builder (the default one can't attach attestations unless the
# daemon runs the containerd image store).
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/../../scripts/lib.sh"

lang="${1:-java}"

bash "${REPO_ROOT}/scripts/builder.sh" ensure

echo
echo "==> building final/${lang} with --sbom and --provenance, pushing to the local registry"
docker buildx build \
  --builder "$BUILDER_NAME" \
  --sbom=true \
  --provenance=mode=max \
  --label "$LABEL" \
  -f "${REPO_ROOT}/final/${lang}/Dockerfile" \
  -t "localhost:${REGISTRY_PORT}/hello:supply-chain" \
  --push \
  "${REPO_ROOT}/apps/${lang}"

echo
echo "==> what the registry now holds for that tag (note the attestation manifests):"
docker buildx imagetools inspect "localhost:${REGISTRY_PORT}/hello:supply-chain"

echo
echo "Dig further with:"
echo "  docker buildx imagetools inspect localhost:${REGISTRY_PORT}/hello:supply-chain --format '{{ json .SBOM.SPDX.packages }}' | head -80"
echo "  docker buildx imagetools inspect localhost:${REGISTRY_PORT}/hello:supply-chain --format '{{ json .Provenance }}'"
