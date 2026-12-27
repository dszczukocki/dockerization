# dockerization — a guide to production-grade Dockerfiles

You build the same small web app again and again, in **Java** (Spring Boot)
or **Node.js** (Express). Each step changes one thing. Then you *measure*
the result: image size, rebuild time, CVE count, or shutdown time.

At the end, the java image is 236 MB instead of ~570 MB. It runs as a
non-root user, its base images are pinned, it has a health check, it is
scanned, and the build can attach an SBOM (step 11). The node image goes
from ~1080 MB to ~155 MB.
(The smallest java image is in step 05: a jlink variant is 89 MB. The final
image does not use it, because you must keep the jlink module list correct by
hand: if the app needs a JDK module that is not in the list, it fails when
it runs.)

There are no theory chapters. Each step is a short README with exact
commands and a "What to observe" section.

## Prerequisites

You need Docker (Docker Desktop on macOS/Windows), `make`, and `bash`. You
do not need a JDK, Maven, or Node. All compilation occurs inside containers
(step 04 shows why). Do this check first:

```bash
make check
```

## How to work through it

```bash
make 01        # build step 01's image
make compare   # see the size/layer table grow as you progress
```

Then open `steps/01-naive/README.md` and follow it. For each step: read the
README (2 min), run the commands, and look at the numbers. Each step uses
the result of the step before it, so do the steps in sequence.

Run all commands from the repository root.

### Doing it in Node.js

`java` is the default and the language the step READMEs narrate. To walk the
same path in node, add `APP=node` to every make command and translate the
java specifics as you read:

|                        | java (README default)         | node                        |
|------------------------|-------------------------------|-----------------------------|
| Build a step           | `make 04`                     | `make 04 APP=node`          |
| Image tags             | `dockerization/app:04-java`   | `dockerization/app:04-node` |
| Code file to edit      | `src/.../HelloController.java`| `apps/node/src/hello.js`    |
| Dependency manifest    | `pom.xml`                     | `package.json`              |
| Health endpoint        | `/actuator/health`            | `/health`                   |

The lessons are the same. Each node Dockerfile has its own comments. The
numbers in the step READMEs are for java. Node's headline numbers:
step 01 is **1085 MB**, multi-stage (04) drops it to **238 MB**, the alpine
and distroless runtimes (05) to **156/155 MB**. Step 05 has two node variants
(alpine, distroless) instead of java's three — jlink has no node equivalent.

| Step | Topic | What you'll watch change |
|------|-------|--------------------------|
| [01](steps/01-naive/README.md) | The naive Dockerfile | Baseline: ~570 MB, root, rebuilds everything every time |
| [02](steps/02-build-context/README.md) | Build context & `.dockerignore` | Context transfer: MBs → KBs; junk stops leaking into the image |
| [03](steps/03-layer-caching/README.md) | Layer ordering & cache | Code-change rebuild: minutes → seconds |
| [04](steps/04-multi-stage/README.md) | Multi-stage builds | Image size: ~570 MB → ~360 MB; no compiler in production |
| [05](steps/05-slim-runtime/README.md) | Slim runtimes & layered jars | ~360 MB → 236/247/89 MB; three runtime options compared |
| [06](steps/06-security/README.md) | Non-root, pinned digests, no leaked secrets | `whoami` → not root; `docker history` shows a leaked build secret (step 08 fixes it) |
| [07](steps/07-runtime-contract/README.md) | HEALTHCHECK, signals, memory | `docker stop`: 10 s kill → graceful shutdown in ~0.2 s |
| [08](steps/08-buildkit/README.md) | BuildKit: cache & secret mounts, multi-arch | Dependency downloads survive cache busts; secrets never hit layers |
| [09](steps/09-tag-push-pull/README.md) | Tagging, push, pull, digests | A real registry on localhost; why `latest` is not a version |
| [10](steps/10-scanning/README.md) | Vulnerability scanning | CVE count: step 01 vs final, side by side |
| [11](steps/11-sbom-provenance/README.md) | SBOM & provenance | What supply-chain metadata ships with your image |
| [12](steps/12-linting/README.md) | Dockerfile linting | `hadolint`: 1 finding (naive) → 2 (final) — not monotonic, and why |
| [13](steps/13-capabilities/README.md) | Capabilities & privilege escalation | `--cap-drop=ALL`: a root `chown` goes from working to `Operation not permitted` |
| [14](steps/14-signing/README.md) | Image signing | `cosign verify` passes on the signed digest, fails the moment the tag is overwritten |
| [15](steps/15-compose/README.md) | Compose: app + database, service networking | One `up` starts both on a private bridge; `db` resolves by name, its port is never published; app waits for the DB to be healthy; heap obeys `mem_limit` (371 MB, not 5880) |
| [16](steps/16-readonly/README.md) | Read-only root filesystem | `--read-only`: java exits 1 without `--tmpfs /tmp`; with it, healthy but `/app` writes are refused |
| [17](steps/17-provenance-labels/README.md) | OCI provenance labels | `docker inspect` reports the exact git commit the image was built from |
| [18](steps/18-ci/README.md) | The CI pipeline | One `make 18` runs lint → build → scan → sign; the same four stages as the GitHub workflow |
| [19](steps/19-test-stage/README.md) | Test stage: the image is your gate | A red test makes `docker build` exit non-zero — no image comes out of a broken commit |
| [20](steps/20-oom/README.md) | OOM under a memory limit | `--memory 64m`: exit 137 (OOM-killed); set the heap below the limit and it is healthy |
| [21](steps/21-registry-cache/README.md) | Registry build cache | A cold CI runner rebuilds in ~6 s instead of ~48 s — cache lives in the registry |
| [22](steps/22-debug-shell-less/README.md) | Debugging a shell-less image | No shell in distroless? Debug from a netshoot sidecar sharing its namespaces |
| final | The reference Dockerfile ([java](final/java/Dockerfile), [node](final/node/Dockerfile), [walkthrough](final/README.md)) | Everything applied, annotated — copy this into real projects |

## Reference material

Once you've done the steps, these are the keep-open companions:

- **[CHEATSHEET.md](CHEATSHEET.md)** — the everyday commands (images,
  containers, volumes, networks, tag/push/pull, build, `.dockerignore`,
  cleanup), grouped by task and cross-linked to the step that teaches each.
- **[TROUBLESHOOTING.md](TROUBLESHOOTING.md)** — symptom → cause → fix, the
  reverse index of the lessons for when you hit a problem in the wild.
- **[final/README.md](final/README.md)** — the reference Dockerfile explained
  decision by decision, mapped to the step that earned each line.

## Your Docker stays clean

Everything this repo creates is labeled `tutorial=dockerization`:
images are tagged `dockerization/app:*`, containers run with `--rm`, the
registry lives in one named volume. One command removes all of it and prints
proof:

```bash
make clean                       # interactive
bash scripts/cleanup.sh --all -y # also removes pulled base images, no questions
```

## Adding a language

The curriculum is language-neutral; only the Dockerfiles are per-language.
`java` and `node` exist — to add another (Go, Python...):

1. Create `apps/<lang>` serving `GET /hello` and a health endpoint on port 8080.
2. Add `steps/NN-*/<lang>/Dockerfile` for each step (same lesson, that
   language's idioms).
3. Run everything with `make NN APP=<lang>` — tagging, compare table, and
   cleanup already understand it.
