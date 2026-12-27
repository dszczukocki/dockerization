#!/usr/bin/env bash
# Signs the final image with cosign (running as a container, nothing
# installed on the host) and verifies the signature. Keys persist in a
# named volume so re-running make 14 doesn't regenerate them.
#
#   scripts/sign.sh java
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

lang="${1:-java}"
COSIGN_IMAGE="cgr.dev/chainguard/cosign:latest"
TAG="localhost:${REGISTRY_PORT}/hello:signed-${lang}"

run_cosign() {
  docker run --rm --network host --label "$LABEL" -u 0 \
    -v "${COSIGN_KEY_VOLUME}:/keys" -w /keys \
    -e COSIGN_PASSWORD= \
    "$COSIGN_IMAGE" "$@"
}

echo "==> tagging and pushing ${IMAGE_REPO}:final-${lang} as ${TAG}"
docker tag "${IMAGE_REPO}:final-${lang}" "$TAG"
docker push "$TAG"

echo
echo "==> signing key pair (persisted in volume ${COSIGN_KEY_VOLUME})"
if docker run --rm --label "$LABEL" -v "${COSIGN_KEY_VOLUME}:/keys" alpine:3.23 test -f /keys/cosign.key 2>/dev/null; then
  echo "already exists, reusing it"
else
  run_cosign generate-key-pair
fi

echo
echo "==> signing ${TAG}"
run_cosign sign --key cosign.key --yes "$TAG"

echo
echo "==> verifying ${TAG}"
run_cosign verify --key cosign.pub "$TAG"
