# 21 — Registry build cache: a warm cache on a cold runner

## What this is

Step 08's cache mount keeps `~/.m2` between builds, but only on *one
machine*. CI runners are usually temporary: each job starts on a new machine
with an empty cache, so each job downloads and compiles everything again.
`--cache-to` / `--cache-from type=registry` pushes the build cache *into
your registry*. The next new runner pulls it from there. The registry keeps
layers, not the `~/.m2` cache mount: after a `pom.xml` change, a new runner
downloads the dependencies again.

## Try it

```bash
make 21          # starts the local registry (5001) and the container-driver builder

CACHE=localhost:5001/hello-buildcache
DF=steps/08-buildkit/java/Dockerfile

# start with an empty builder (step 08 can have filled its local cache):
bash scripts/builder.sh rm && bash scripts/builder.sh ensure

# COLD: the builder has no local cache. It builds everything AND pushes the
# cache to the registry (mode=max also keeps the build stages):
docker buildx build --builder dockerization-builder \
  --cache-to   type=registry,ref=$CACHE,mode=max \
  --cache-from type=registry,ref=$CACHE \
  -t localhost:5001/hello:cachedemo --push -f $DF apps/java

# Simulate a new runner: remove the builder, so its local cache is gone.
bash scripts/builder.sh rm && bash scripts/builder.sh ensure

# WARM: the same command on the empty builder — the layers come from the registry:
docker buildx build --builder dockerization-builder \
  --cache-to   type=registry,ref=$CACHE,mode=max \
  --cache-from type=registry,ref=$CACHE \
  -t localhost:5001/hello:cachedemo --push -f $DF apps/java
```

## What to observe

- **Cold ≈ 48 s, warm ≈ 6 s**. Both builders had *no local cache*. The only
  difference: for the warm build, the layers were in the registry.
- The warm build log starts with `importing cache manifest from
  localhost:5001/hello-buildcache`. Then it shows **11** steps as `CACHED`,
  also the Maven download and the compilation. Nothing ran again; BuildKit
  pulled the results.
- `mode=max` keeps all stages in the cache, also the build stage where the
  slow work occurs. The default (`mode=min`) keeps only the layers of the
  final image, so the compilation would run again.
- On GitHub Actions, the same solution is `type=gha` (the GitHub cache
  service) instead of `type=registry`. Both keep the cache outside the
  runner.
- If you run the "cold" command again later, it is not cold: the cache is
  already in the registry.

## Why it matters in production

- CI runners usually have no permanent disk and keep nothing between jobs.
  Without an external cache, a build that takes 30 seconds on your laptop
  takes 5 minutes *each time* in CI.
- You already have a registry for your images. It can also keep the cache,
  so you need no more infrastructure.
- Faster CI gives developers test results sooner after each push.

Next: [22 — debugging a shell-less image](../22-debug-shell-less/README.md):
debug a distroless container that has no shell.
