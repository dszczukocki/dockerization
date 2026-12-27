# 07 — The runtime contract: health, signals, memory

## What this is

In production, an orchestrator (Docker, Compose, Kubernetes) runs your
container. Your image must tell it three things:

- *Is the app healthy?* — a `HEALTHCHECK`.
- *Will the app stop cleanly?* — the app must receive `SIGTERM` (signal
  handling).
- *How much memory can the app use?* — the heap must fit the container's
  memory limit.

## Try it

```bash
make 07

docker run --rm -d -p 8080:8080 --memory 256m --read-only --tmpfs /tmp \
  --name hello --label tutorial=dockerization dockerization/app:07-java

# run this command several times during the next ~20 s and look at the status:
docker ps --filter name=hello --format '{{.Names}}: {{.Status}}'
until curl -sf localhost:8080/actuator/health >/dev/null; do sleep 1; done   # wait until the app starts
curl localhost:8080/hello
```

Graceful shutdown — compare with the step 01 image, which uses a shell-form
`CMD`:

```bash
docker run --rm -d --name naive --label tutorial=dockerization dockerization/app:01-java
sleep 8
time docker stop naive     # SIGTERM goes to /bin/sh; java does not get it
time docker stop hello     # SIGTERM goes to java (PID 1); Spring stops cleanly
```

## What to observe

- The `docker ps` status changes from `(health: starting)` to `(healthy)`.
  If the health endpoint stops answering, the status changes to
  `(unhealthy)`. "Running" and "working" are not the same.
- `curl /hello` → `"maxHeapMb":185`. This is 75% of the 256 MB *container
  limit* (a little less than 192, because the JVM does not count one
  survivor space in the reported maximum). The JVM reads the container
  limit by itself, but by default it uses only 25% of it for the heap
  (~64 MB here). `-XX:MaxRAMPercentage=75.0` lets the app
  use most of the memory that you give it.
- `docker stop naive` takes the full **10 s**: Docker waits for the grace
  period, then sends `SIGKILL`. `docker stop hello` takes **~0.2 s**: Spring
  completes the requests in progress and stops on `SIGTERM`. Without this,
  each deploy drops requests.
- The container ran with `--read-only`: only `/tmp` is writable. You must
  give `--tmpfs /tmp`. Without it, this image does not start, because Tomcat
  needs a writable temp directory. Step 16 explains this.

## Why it matters in production

- Without graceful shutdown, each rolling deploy causes a short burst of
  HTTP 502 errors.
- Health checks control traffic: the orchestrator must not send requests to
  a JVM that is still starting or that has stopped working.
- Kubernetes ignores the Docker `HEALTHCHECK` and uses its own probes. But
  the probes call the same *endpoint* that you use here.

Next: [08 — BuildKit](../08-buildkit/README.md): caches that stay valid when
layers change, and secrets that are never stored in a layer.
