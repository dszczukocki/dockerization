# 18 — The pipeline: everything, automated

## What this is

In steps 04–17, you did each task by hand. A real project does all of them
on each push, automatically. `scripts/ci.sh` runs the *same scripts that you
already used* as one pipeline: lint → build → scan → sign. The build and sign
stages stop the pipeline if they fail. Locally, the lint and scan stages only
report. `.github/workflows/docker.yml` is the same pipeline for GitHub
Actions. There, a CVE stops the pipeline at the scan stage, and a hadolint
error (not a warning) stops it at the lint stage. This step
has no new Docker technique.

## Try it

```bash
make 18            # runs the whole pipeline locally (make 18 APP=node works too)
```

This command runs these stages, in sequence, with the scripts from earlier
steps:

1. **lint** `final/<lang>/Dockerfile` with hadolint (→ 12)
2. **build** the final image, with the git commit in its labels (→ 04–08, 17)
3. **scan** it for HIGH/CRITICAL CVEs with Trivy (→ 10)
4. **push** to the local registry, then **sign + verify** with cosign (→ 09, 14)

Then read the GitHub Actions file. It has the same four stages, and GitHub
runs them on each push:

```bash
cat .github/workflows/docker.yml
```

## What to observe

- One command does the second half of the tutorial and ends with
  `pipeline green ✔`. The important part: all stages run **each time, in the
  same sequence, and no stage is forgotten**.
- Each stage is the script from its own step, with no changes. CI is not a
  new system; it runs your commands automatically.
- The local run only *reports* CVEs. The workflow **fails** on them
  (`exit-code: '1'`). With this one line, a vulnerable image cannot be
  merged. The comment in `scripts/ci.sh` shows where to add it locally.
- The workflow scans and signs the **digest** from the build step, not a
  tag (steps 09 and 14). Thus, a tag that moves cannot change what is signed.
- The build sets `VCS_REF` from `${{ github.sha }}`, so each pushed image
  has the commit that made it (step 17).

## Why it matters in production

- You do not have to ask "Did someone scan or sign this?" The pipeline does
  it, and people review the pipeline like other code. Security settings
  cannot be removed without a review.
- A green pipeline is evidence: this digest was linted, built, scanned, and
  signed. An admission controller (step 14) can refuse images without this
  evidence.
- A new teammate does not have to remember the steps. A `git push` is
  sufficient; the pipeline does the rest.

This is the end of the core path: a 570 MB image that runs as root became a
236 MB image that is non-root, pinned, health-checked, scanned, signed, and
labeled with its commit, and a pipeline builds it. Your result to keep is
`final/` (see [final/README.md](../../final/README.md)). `make clean`
removes everything that the tutorial made.

Steps 19–22 are optional extra lessons. Each one adds one idea.

Next: [19 — the test stage](../19-test-stage/README.md): make the build itself
refuse to produce an image from a red test suite.
