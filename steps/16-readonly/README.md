# 16 — Read-only root filesystem

## What this is

This step has no new Dockerfile. It uses a run-time flag on the image from
`final/`. In step 06, the app user cannot change the app's own files.
`--read-only` makes the *full* filesystem read-only. Then an attacker in the
process cannot add a program, change a configuration file, or keep any file.
But some runtimes need a writable temporary directory. You give only that
directory with `--tmpfs`. (Step 07 already used these flags; this step
shows why.)

## Try it

```bash
make 16      # builds the final image

# 1) only read-only — Tomcat needs a temp directory, so java does not start:
docker run --rm --read-only --label tutorial=dockerization dockerization/app:final-java
#   → exits 1: "Unable to create tempDir. java.io.tmpdir is set to /tmp"

# 2) give only /tmp as an in-memory tmpfs — it starts and is healthy:
docker run --rm -d --name locked --read-only --tmpfs /tmp \
  -p 8080:8080 --label tutorial=dockerization dockerization/app:final-java
until curl -sf localhost:8080/actuator/health >/dev/null; do sleep 1; done   # wait until the app starts
curl -s localhost:8080/hello                       # works
docker exec locked sh -c 'echo x > /app/pwned.txt' # → Read-only file system
docker rm -f locked
```

Node needs no temporary directory. Compare (build it first with
`make final APP=node`):

```bash
docker run --rm -d --name locked -p 8080:8080 --read-only \
  --label tutorial=dockerization dockerization/app:final-node
until curl -sf localhost:8080/health >/dev/null; do sleep 1; done   # wait until the app starts
curl -s localhost:8080/hello          # works with no --tmpfs
docker rm -f locked
```

## What to observe

- With only `--read-only`, java **exits 1** before it can answer a request:
  the embedded Tomcat writes work files in `java.io.tmpdir`. This failure is
  useful: it tells you which path the app must be able to write.
- With `--tmpfs /tmp`, the app is **healthy**, but `echo … > /app/...` fails
  with `Read-only file system`. The app runs, but no change that it (or an
  attacker) makes stays after a restart.
- The node image runs read-only **without `--tmpfs`**: Express writes no
  files. Each runtime has different needs, and `--read-only` makes you
  find out which paths your app writes.
- `--tmpfs` is in memory. Docker removes its contents when the container
  stops. Use it for temporary files only. Keep real data in a named volume
  (step 15).

## Why it matters in production

- A read-only root filesystem stops many attacks: an attacker cannot keep a
  web shell, replace a program, or change the configuration. In Kubernetes,
  use `securityContext.readOnlyRootFilesystem: true` and `emptyDir` volumes,
  the same as `--read-only` and `--tmpfs`.
- You get a clear list of the paths that the app writes: usually only `/tmp`,
  sometimes a cache directory.
- Use it together with step 06 (non-root) and step 13 (no capabilities): an
  attacker in the container has no privileges and cannot keep any file.

Next: [17 — provenance labels](../17-provenance-labels/README.md): record in
the image the git commit that it was built from.
