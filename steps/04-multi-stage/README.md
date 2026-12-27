# 04 — Multi-stage builds

## What this is

The build needs Maven, a JDK, the source code, and a dependency cache. The
*runtime* needs only a JRE and one jar. A multi-stage build uses a large
image to compile and a small image to ship. Only the files that you copy
with `COPY --from=build` go into the final image.

## Try it

```bash
make 04
make compare

docker run --rm -d -p 8080:8080 --name hello --label tutorial=dockerization dockerization/app:04-java
until curl -sf localhost:8080/actuator/health >/dev/null; do sleep 1; done   # wait until the app starts
curl localhost:8080/hello
docker stop hello
```

## What to observe

- `make compare`: **~570 MB → ~360 MB**. The app and its behavior are the
  same.
- See what is not there:
  `docker run --rm --entrypoint sh dockerization/app:04-java -c 'which mvn javac; ls /app'`
  — `which` finds no Maven and no compiler, and `/app` contains only
  `app.jar`. There is no source code and no junk.
- The layer caching from step 03 continues to work. It is in the build stage.

## Why it matters in production

- If an attacker gets into the container, there are no build tools to use
  and no source code to steal.
- This is also why your computer needs no JDK: the Dockerfile defines the
  build environment, so CI and laptops build the same way.

Next: [05 — slim runtimes](../05-slim-runtime/README.md): three ways to make
the remaining ~360 MB smaller, and a jar layout that makes pushes small.
