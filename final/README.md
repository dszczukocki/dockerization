# final — the reference Dockerfile, decision by decision

`java/Dockerfile` and `node/Dockerfile` are the take-home artifacts: all
techniques from the steps, with comments. This page lists each decision, the
step that teaches it, and the reason in one line. Read it before you copy a
Dockerfile into a real project. Each line has a reason: if you remove a line,
know which lesson you remove.

Build them: `make final` (or `make final APP=node`).

| Decision | Step | Why it's there |
|----------|------|----------------|
| **Multi-stage** — `FROM … AS build`, then a second `FROM` | 04 | The compiler, package manager, and source code are not in the production image. ~570 MB → ~360 MB (java); step 05 then gets to 236 MB. |
| **Manifest copied before source** (`pom.xml` / `package*.json` first) | 03 | Node: a code edit does not make the dependency layer invalid. Java: `pom.xml` and `src` go into one build step, and the cache mount (08) protects the download. |
| **`--mount=type=cache`** on the deps install | 08 | The dependency download survives *even a manifest change* — the cache is independent of layer invalidation. |
| **Prod-only deps** (`npm ci --omit=dev`) | 04 | Dev/test tooling never ships. (Java: Maven does not package `test`-scope dependencies.) |
| **Layered artifact** (jar `extract --layers` / `node_modules` split out) | 05 | Dependencies and app code become separate layers; a code change re-uploads KB, not the whole tree. |
| **Slim runtime base** (`jre-alpine` / `node:24-alpine`) | 05 | Small base that keeps a shell for debugging. Distroless removes the shell; jlink makes the smallest JVM. See step 05's variants. |
| **Base pinned by `@sha256:` digest** | 06 | The registry can't swap what you build on; the base image is the same on each build. |
| **`--platform=$BUILDPLATFORM` on the build stage** | 08 | Build once on the native arch (bytecode / pure-JS is portable) instead of emulating each target. |
| **Dedicated non-root user** (`adduser app` / the image's `node`) + `USER` | 06 | A container breakout starts as an unprivileged user, not root. `whoami` → `app`. |
| **Files stay root-owned** (no `chown` to the app user) | 06 | The app can read itself but not rewrite itself — least privilege for files. |
| **`EXPOSE 8080`** | — | Documents the contract port (`GET /hello` + health). |
| **Heap that fits the memory limit** (`MaxRAMPercentage` / `--max-old-space-size`) | 07, 20 | Java: the heap is 75% of the container limit (the JVM default is 25%). Node: a fixed 192 MB cap; keep it below your `--memory` value by hand. |
| **`HEALTHCHECK` hitting the real endpoint** | 07 | "Running" is not "working". `docker ps` and `compose ps` show the status; Kubernetes probes call the same endpoint. |
| **Exec-form `ENTRYPOINT`** | 07 | The process is PID 1, receives `SIGTERM`, and shuts down gracefully instead of being `SIGKILL`ed. |
| **OCI labels** (`org.opencontainers.image.revision/source/created`) via `ARG` | 17 | The image names the commit it was built from; `ARG` and `LABEL` are last, so a new commit changes only the labels; all layers come from the cache. |

Techniques that aren't lines in this file but ship *with* the image:

| Decision | Step | Where it lives |
|----------|------|----------------|
| **`.dockerignore`** next to the context | 02 | A sibling file; keeps junk out of `COPY` and the context tarball small. |
| **Scanning / SBOM / provenance / signing** | 10, 11, 14 | Applied to the built image in CI, not baked into the Dockerfile. |
| **Linting** the Dockerfile itself | 12 | `hadolint` in `make 12`. |
| **Capabilities dropped, ports not over-published** | 13, 15 | Run-time and topology decisions (`--cap-drop=ALL`, compose `ports:`), not image content. |
| **Read-only rootfs + `--tmpfs`** | 16 | A run-time flag (`--read-only --tmpfs /tmp`); the image is designed to tolerate it (writes only to `/tmp`, and node not even that). |

The java and node files differ only where the language forces it (jar layer
extraction vs `node_modules`, `JAVA_TOOL_OPTIONS` vs `NODE_OPTIONS`); every
row above applies to both.
