# CLAUDE.md

Teaching repo: production-grade Dockerfiles learned by building the same tiny
Spring Boot app over and over, each step measurably better (size, rebuild
time, CVEs, shutdown time). Learners go through `steps/01-*` … `steps/22-*`
in order (steps 09, 10, 12, 13, 14, 15, 16, 18, 20, 21, 22 add no Dockerfile —
they push, scan, lint, sign, orchestrate, run, or harden the built image; 11
builds `final/` with attestations; 17 only adds OCI labels to `final/`).
Steps 19–22 are a Tier-2 addendum after the CI capstone (18): test-gate,
OOM, registry cache, shell-less debugging.
`final/<lang>/Dockerfile` is the annotated take-home artifact.

## Commands

```bash
make check            # verify host prereqs (docker, buildx, make — nothing else)
make 01 .. make 22    # build/run a step (APP=java default, e.g. make 04 APP=java)
make compare          # size/layer table of all built tutorial images
make registry-up      # local registry:2 on localhost:5001
make clean            # remove EVERYTHING the tutorial created, with printed proof
```

There are no unit tests; verification = build each step, run the commands in
its README, and confirm the "What to observe" claims.

## Hard rules

- **No host pollution.** Every image/container gets `--label tutorial=dockerization`
  (the build wrapper in `scripts/lib.sh` adds it); images are tagged
  `dockerization/app:<step>-<lang>`; containers run with `--rm`; volumes and
  the buildx builder are named `dockerization-*`. Anything new you create
  must follow this so `scripts/cleanup.sh` can remove it — and update
  cleanup.sh (incl. its `--all` base-image list) when you add a new pulled
  image, volume, or generated file. This also applies to ad-hoc
  `docker build` commands in READMEs (even `--target` or untagged builds).
- **Host needs only Docker + make + bash.** Never add a step that requires a
  host JDK/Maven/node — compilation happens inside build stages by design.
- **README style is fixed**: What this is → Try it (copy-paste commands) →
  What to observe → Why it matters in production. ≤ ~60 lines, no theory
  essays. Numbers in READMEs are *measured on a real run*, not estimated —
  if you change a Dockerfile, re-run and update the numbers.
- **README language is ASD-STE100 Simplified Technical English**: short
  sentences, active voice, one instruction per sentence, simple approved
  words, no idioms or marketing tone, the same term for the same thing.
- **Copy-paste commands must work as pasted**: after `docker run -d`, wait
  for the health endpoint before `curl`
  (`until curl -sf localhost:8080/actuator/health >/dev/null; do sleep 1; done`);
  no `<placeholder>` inside a runnable line; no command that reuses a
  container name that is still running.
- Steps are cumulative: step N's Dockerfile carries every earlier fix.
  Changing an earlier technique means propagating it through later steps and
  `final/`.

## Layout

- `apps/<lang>/` — demo app. Contract: `GET /hello` + health endpoint on
  port 8080 (`/actuator/health` for java, `/health` for node). `/hello`
  deliberately reports the runtime version, `user`, `maxHeapMb` so steps have
  observable output. The message string is in
  `apps/java/src/main/java/demo/HelloController.java` and
  `apps/node/src/hello.js`. `java` (Spring Boot) and `node` (Express) exist;
  new languages add `apps/<lang>` + `steps/NN-*/<lang>/Dockerfile` and
  everything works via `make NN APP=<lang>`. Step 05's variant set differs per
  language (java: distroless+jlink, node: distroless) — `build_step_variants`
  in lib.sh builds whatever `Dockerfile.*` files exist. Step READMEs narrate
  java; the main README explains the node mapping.
- `steps/NN-topic/README.md` + `steps/NN-topic/<lang>/Dockerfile[.variant]`.
  Anti-examples are variants (`Dockerfile.leaky`, `Dockerfile.secret`).
- `scripts/lib.sh` — constants (label, tag repo, names, port) and
  `build_step`; source it rather than duplicating docker invocations.
- Learner-facing docs (READMEs, CHEATSHEET.md, TROUBLESHOOTING.md) must not
  point to CLAUDE.md; put the needed fact in the doc itself.

## Gotchas learned the hard way

- Registry runs on **5001** — port 5000 is taken by AirPlay on macOS.
- Multi-arch and `--sbom`/`--provenance` don't work on the default builder
  here (overlay2 store, not containerd). Use `scripts/builder.sh ensure`:
  a docker-container builder with `--driver-opt network=host`. Do NOT attach
  the builder to a custom docker network — BuildKit sandboxes can't reach
  Docker's embedded DNS (127.0.0.11) and all external pulls fail.
  `builder.sh ensure` also starts the registry (even if the builder exists).
- `apps/<lang>/.dockerignore` and `apps/<lang>/junk/` are *created by the
  learner during step 02* (gitignored, removed by cleanup). Don't commit
  either; don't "fix" their absence.
- Don't use `mvn -o` after `dependency:go-offline` — go-offline misses some
  plugin artifacts and offline builds fail cold.
- Base images in steps 06+ are pinned by digest on purpose (that's the
  lesson); update digests deliberately, in all files at once (steps 06–08 +
  final), per language.
- Unpinned demo images (`alpine:3.23` in jlink/leaky/secret/sign.sh/steps
  14–15) must stay on a supported Alpine release — alpine 3.20 went EOL in
  April 2026. Bump all uses and cleanup.sh's `--all` list together.
- JVM heap facts the READMEs rely on: the JVM reads the container limit by
  itself, but defaults to 25% of it; `MaxRAMPercentage=75` is what gives
  185 MB at 256m / 371 MB at 512m. Node's `--max-old-space-size=192` is a
  fixed number that ignores the limit. Don't write "the JVM uses host RAM".
- **Pin GitHub Actions by full commit SHA**, never by tag. On 2026-03-19,
  76 of 77 `aquasecurity/trivy-action` tags were repointed to
  credential-stealing malware (CVE-2026-33634; also `setup-trivy`, Trivy
  v0.69.4, and Docker Hub `aquasec/trivy` 0.69.5/0.69.6). Only v0.35.0 was
  unaffected. The same applies to tool images that `scripts/*.sh` run with
  the Docker socket mounted: `scripts/scan.sh` pins `aquasec/trivy:0.77.0`
  (bump it and cleanup.sh's `--all` list together).
- `apps/node/package-lock.json` is committed and required (`npm ci`).
  Regenerate it inside a container (`docker run --rm --label
  tutorial=dockerization -v "$PWD/apps/node:/app" -w /app node:24-alpine
  npm install --package-lock-only`), never with host npm.
- Step 15's compose Postgres (`postgres:18-alpine`) mounts its volume at
  `/var/lib/postgresql`, **not** `/var/lib/postgresql/data` — postgres 18
  moved PGDATA into a version subdir, and the old `/data` mount makes the
  container exit 1 with "PostgreSQL data … (unused mount/volume)". Keep the
  mount at the parent dir if you bump the tag.
