#!/usr/bin/env bash
# Prints a table of every tutorial image built so far: the "watch it get
# better" payoff. Run it after each step.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

tags=$(docker images "$IMAGE_REPO" --format '{{.Tag}}' | sort)
if [ -z "$tags" ]; then
  echo "No tutorial images built yet. Start with: make 01"
  exit 0
fi

printf '%-42s %10s %8s\n' "IMAGE" "SIZE" "LAYERS"
printf '%-42s %10s %8s\n' "-----" "----" "------"
for tag in $tags; do
  size=$(docker image inspect --format '{{.Size}}' "$IMAGE_REPO:$tag" | awk '{printf "%.0f MB", $1/1024/1024}')
  layers=$(docker image inspect --format '{{len .RootFS.Layers}}' "$IMAGE_REPO:$tag")
  printf '%-42s %10s %8s\n' "$IMAGE_REPO:$tag" "$size" "$layers"
done
