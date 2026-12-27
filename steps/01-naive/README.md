# 01 — The naive Dockerfile

## What this is

This is the Dockerfile that most people write first. It has one stage and a
full Maven + JDK base image. It copies everything with `COPY . .`, compiles
inside the image, and runs as root. It works. In this step, you measure what
it costs.

## Try it

```bash
make 01
make compare

# it really works:
docker run --rm -d -p 8080:8080 --name hello --label tutorial=dockerization dockerization/app:01-java
until curl -sf localhost:8080/actuator/health >/dev/null; do sleep 1; done   # wait until the app starts
curl localhost:8080/hello
docker stop hello
```

## What to observe

- **Size**: `make compare` shows ~570 MB — for an app whose jar is ~20 MB.
  The image ships Maven, a full JDK, your sources, and the downloaded
  dependency cache. None of that is needed to *run* the app.
- **User**: `curl localhost:8080/hello` → `"user":"root"`. If an attacker
  breaks out of the container, the attacker starts with root privileges.
- **Rebuild cost**: run `make 01` again. It is fast, because all layers come
  from the cache. Now change the message string in
  `apps/java/src/main/java/demo/HelloController.java` and run `make 01`
  again. Maven downloads all dependencies and compiles *everything* again.
  This takes minutes for a one-line change, because `COPY . .` made all
  cached layers after it invalid.

## Why it matters in production

- Each node pulls the full image on each deploy. Large images make rollouts
  slow and registry storage expensive.
- Compilers and source code in the image give an attacker more tools, and
  they expose your source code.
- A Dockerfile that cannot use the cache makes each CI build slow.

Next: [02 — build context](../02-build-context/README.md): stop sending
unnecessary files to the Docker daemon.
