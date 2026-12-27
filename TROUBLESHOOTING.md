# Troubleshooting — symptom → cause → fix

The tutorial teaches these fixes in order; this is the reverse index, for when
you hit the symptom in the wild. `→ NN` points at the step that covers it.

## Build

**Every build re-downloads all dependencies / rebuilds everything.**
Cause: you `COPY . .` before installing deps, so any source edit invalidates
the dependency layer. Fix: copy the manifest (`pom.xml` / `package*.json`)
and install *first*, copy source *after*; add a BuildKit cache mount so the
download survives even a manifest change. `→ 03, 08`

**Build sends hundreds of MB of "context" before it even starts.**
Cause: no `.dockerignore`, so `.git/`, `node_modules/`, `target/`, build junk
all go into the context that Docker sends to the daemon. Fix: add
`.dockerignore` in the root of the build context. See `CHEATSHEET.md` → `.dockerignore`. `→ 02`

**`--build-arg` / secret value shows up in `docker history`.**
Cause: `ARG` and `ENV` values, and files you `COPY` then `rm`, are stored in
layers forever. Fix: never pass secrets as `ARG`/`ENV`; use a BuildKit secret
mount (`RUN --mount=type=secret,...`) — it's present during the `RUN` and in
no layer. `→ 06, 08`

**A multi-platform build (`--platform a,b`), `--sbom`, or `--provenance` fails
on the default builder.**
Cause: the default `docker` driver with the classic image store cannot store
multi-platform images or attestations. Fix: use a `docker-container`
builder — `bash scripts/builder.sh ensure`. Do not connect that builder to a
custom Docker network: then BuildKit cannot resolve DNS names. `→ 08, 11`

**Layer cache never hits in CI, although nothing changed.**
Cause: a new CI runner has no local cache. Fix: use `--cache-from` and
`--cache-to` with a registry (or `type=gha` on GitHub Actions). `→ 21`

## Image size

**Image is 500 MB–1 GB for a tiny app.**
Cause: the whole build toolchain (JDK+Maven / full node image + dev deps)
ships to production. Fix: multi-stage build — compile in a `build` stage,
`COPY --from=build` only the artifact into a slim runtime. `→ 04, 05`

**Runtime image still has a compiler / `npm` / `git` in it.**
Cause: your final `FROM` is the build image, or you have only one stage.
Fix: start the final stage `FROM` a JRE/slim/distroless base, and copy only
the files that the app needs to run. `→ 04, 05`

## Runtime

**`docker stop` takes 10 seconds, then the app is killed hard.**
Cause: the app isn't PID 1 (shell-form `CMD`/`ENTRYPOINT` wraps it in `/bin/sh`
that swallows `SIGTERM`), so it never gets the signal and Docker `SIGKILL`s it
after the grace period. Fix: exec-form `ENTRYPOINT ["java","-jar",...]` so the
process is PID 1 and shuts down gracefully. `→ 07`

**Container is `Up` but requests fail / it never becomes `healthy`.**
Cause: no `HEALTHCHECK`, or it probes the wrong port/path. "Running" ≠ "ready".
Fix: add `HEALTHCHECK` hitting the real health endpoint; give it a
`--start-period` so that a slow start does not show as unhealthy. `→ 07, 15`

**Container stops with exit code 137 (OOM-killed).**
Cause: the process used more memory than the container limit. Usually the
heap setting is too large for the limit (for example, a fixed `-Xmx` or
`--max-old-space-size` above `--memory`). Check with
`docker inspect -f '{{.State.OOMKilled}}' <container>`. Fix: set the limit
and the heap together: `--memory` (or compose `mem_limit`) with
`-XX:MaxRAMPercentage=75` for the JVM, or a `--max-old-space-size` well
below the limit for Node. `→ 07, 20`

**The JVM heap is much larger or smaller than you expect.**
Cause: with no memory limit, the JVM sizes its heap from all memory of the
Docker host/VM. With a limit, it uses only 25% of the limit by default. In
this repo, `/hello` shows `maxHeapMb: 5880` with no limit and `371` with
`mem_limit: 512m` and this repo's `MaxRAMPercentage=75` (the default would be
~128). Fix: set a limit and `-XX:MaxRAMPercentage`. `→ 07, 15`

**`permission denied` writing a file, or after switching to a non-root user.**
Cause: the process runs as a uid that doesn't own the path (files stay
root-owned by design; a bind-mounted host dir has host uids). Fix: `chown` the
specific writable dir in the build, or run with a matching `--user`. Keeping
the app files read-only is usually the correct decision. `→ 06`

**`chown` or a raw socket works locally but fails in prod with
`Operation not permitted`.**
Cause: prod removes Linux capabilities (`--cap-drop=ALL`). Fix: do not
depend on root privileges. Add back only the capability that you need
(`--cap-add`), or change the design so that you need none. `→ 13`

## Registry & networking

**`docker push` to `localhost:5000` fails with `403 Forbidden` or `connection refused`.**
Cause: on macOS, AirPlay Receiver uses port 5000. Fix: this repo's registry
uses port **5001**. `→ 09`

**`denied` / `unauthorized` pushing to a remote registry.**
Cause: not logged in, or the tag isn't registry-qualified. Fix: `docker login
<registry>`, then tag as `<registry>/<repo>:<tag>` before pushing. `→ 09`,
`CHEATSHEET.md` → Pushing & pulling.

**Two environments run "the same" `:latest` but behave differently.**
Cause: `latest` is a moving pointer, not a version. Fix: deploy by immutable
tag (`1.4.2`) or, better, by digest (`@sha256:…`). `→ 09`

**Containers can't reach each other by name.**
Cause: they're on the default bridge (no DNS between containers) or on
different networks. Fix: put them on one user-defined network / compose
project; address peers by **service name**. `→ 15`, `CHEATSHEET.md` → Networks.

**`cosign verify` fails right after someone re-pushed the tag.**
Cause: the signature is keyed to a *digest*; overwriting the tag points it at
an image that is not signed. This is the intended behavior. Fix: pull/deploy the signed
digest, and sign in CI so tags can't drift. `→ 14`

## Data & cleanup

**Data vanished when the container was recreated.**
Cause: it lived in the container's writable layer, not a volume. Fix: mount a
named volume at the data path; `down`/recreate keeps it, `down -v` drops it.
`→ 15`, `CHEATSHEET.md` → Volumes.

**Disk keeps filling up.**
Cause: dangling images, stopped containers, orphaned volumes, build cache.
Fix: run `docker system df` to see what uses the disk, then the applicable
`prune` command. For this repo, `make clean` removes only what the tutorial
made. See `CHEATSHEET.md` → Cleanup.
