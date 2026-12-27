#!/usr/bin/env bash
# The capstone: every earlier step, wired into one pipeline — the same thing
# CI runs on every push, only here it runs locally against the same scripts you
# invoked by hand. Each tool runs as a container; everything is labeled
# tutorial=dockerization, so `make clean` still removes all of it.
#
#   scripts/ci.sh [lang]        # default java
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
lang="${1:-java}"

stage() { echo; echo "══════════ $1"; }

stage "1/4  lint the Dockerfile (hadolint)                     → 12"
bash "$REPO_ROOT/scripts/lint.sh" "$REPO_ROOT/final/${lang}/Dockerfile"

stage "2/4  build the final image, stamped from git            → 04–08, 17"
make -C "$REPO_ROOT" -s final APP="$lang"

stage "3/4  scan for HIGH/CRITICAL CVEs                         → 10"
bash "$REPO_ROOT/scripts/scan.sh" "${IMAGE_REPO}:final-${lang}"
# A real pipeline *gates* here — add `--exit-code 1` to the trivy call in
# scan.sh and a CVE turns this report into a red build. Left as a report so
# the tutorial run always completes; the workflow file flips the switch on.

stage "4/4  push to a registry, then sign + verify             → 09, 14"
bash "$REPO_ROOT/scripts/registry.sh" up
bash "$REPO_ROOT/scripts/sign.sh" "$lang"

echo
echo "══════════ pipeline green for ${lang} ✔  (lint · build · scan · sign)"
echo "the same four stages live in .github/workflows/docker.yml, run by GitHub."
