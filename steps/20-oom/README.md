# 20 — OOM: exit 137 under a memory limit

## What this is

This step has no new Dockerfile. It runs the image from `final/` with memory
limits. Step 07 set the heap size from the container limit. This step shows
the failure that this prevents. If the container gets less memory than the
runtime needs, the kernel's OOM killer sends `SIGKILL`. The process stops
with **exit code 137** (128 + 9). There is no stack trace and no graceful
shutdown.

## Try it

```bash
make 20            # builds the final image

# 1) limit too small — the JVM cannot start in 64 MB:
docker run --rm --memory 64m --memory-swap 64m --read-only --tmpfs /tmp \
  --label tutorial=dockerization dockerization/app:final-java ; echo "exit: $?"

# 2) enough memory — healthy, and the heap is 75% of the *limit* (step 07):
docker run --rm -d --name ok --memory 256m --memory-swap 256m --read-only --tmpfs /tmp \
  -p 8080:8080 --label tutorial=dockerization dockerization/app:final-java
sleep 15 && curl -s localhost:8080/hello ; docker rm -f ok

# 3) heap too large — a 320 MB heap with a 256 MB limit; the OOM killer stops it:
docker run --rm --memory 256m --memory-swap 256m --read-only --tmpfs /tmp \
  -e JAVA_TOOL_OPTIONS='-Xms320m -Xmx320m -XX:+AlwaysPreTouch' \
  --label tutorial=dockerization dockerization/app:final-java ; echo "exit: $?"
```

The node image sets its heap limit with a *fixed* number
(`--max-old-space-size=192`), not a percentage. This number does not change
with the container limit (build it first with `make final APP=node`):

```bash
docker run --rm --memory 16m --memory-swap 16m \
  --label tutorial=dockerization dockerization/app:final-node ; echo "exit: $?"   # 137
docker run --rm -d --name n --memory 96m -p 8080:8080 \
  --label tutorial=dockerization dockerization/app:final-node
sleep 5 && curl -s localhost:8080/hello ; docker rm -f n   # runs, but maxHeapMb 195 > 96!
```

## What to observe

- `--memory 64m` → **exit 137**. `--memory-swap` is the same as `--memory`,
  so the container cannot use swap. The kernel stops the process
  immediately.
- `--memory 256m` → healthy, `"maxHeapMb":185`: 75% of the limit, because
  the final image sets `-XX:MaxRAMPercentage=75.0`. The JVM reads the
  container (cgroup) limit.
- A heap that is larger than the limit (`-Xms320m` with `AlwaysPreTouch`, so
  the JVM uses all of it at start) → **137** again. A limit helps only if
  the heap fits *below* it. With the percentage flag, you do not have to
  calculate this yourself.
- Node shows `"maxHeapMb":195` in a 96 MB container. Its
  `--max-old-space-size=192` is a fixed number and does not know the
  limit. The app runs while it is idle, but more load can cause exit 137.
  For Node, set the heap limit *by hand* below the container limit. The
  JVM percentage follows the limit for you.
- To check if Docker stopped a container because of memory:
  `docker inspect -f '{{.State.OOMKilled}}' <container>` (only for a
  container that was not started with `--rm`).

## Why it matters in production

- Exit code 137 means that the process got `SIGKILL`. If `OOMKilled` is
  `true` (in Kubernetes: reason `OOMKilled`), the process used more memory
  than its limit. The cause can be a heap setting that is too large, or a
  memory leak.
- A memory *limit* without a correct *heap* setting causes a loop: the
  runtime uses more than the limit, the kernel stops it, the orchestrator
  starts it again, and it fails again. It looks like a bug, but it is a
  configuration error.
- Always set the limit and the heap together: `--memory` (or Kubernetes
  `resources.limits.memory`) and a heap setting below it. Use a percentage
  for the JVM and a fixed value that you select for Node.

Next: [21 — registry build cache](../21-registry-cache/README.md): keep the
build cache in the registry, so that a new CI runner builds in seconds.
