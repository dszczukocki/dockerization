# 05 — Slim runtimes and layered jars

## What this is

This step makes two independent changes:

1. **A smaller runtime base image.** There are three options. Each has a
   cost:
   - `eclipse-temurin:25-jre-alpine` — small, and it has a shell for debugging.
   - `gcr.io/distroless/java25-debian13` — no shell; fewer tools for an attacker.
   - `jlink` custom runtime — you select the JVM modules; the smallest JVM.
2. **Layered jars.** A Spring Boot jar is one file of 20+ MB. If one byte of
   your code changes, the full file is a new layer. The Dockerfile extracts
   the jar into parts and copies the dependencies (which change rarely) into
   their own layer. Then a code change makes a new layer of only a few
   hundred KB.

## Try it

```bash
make 05          # builds all three variants
make compare
```

Now see the result of the layered jar: find which layer digests change when
*only the code* changes. Do these steps in this sequence, so that the two
lists show the layers before and after the same change:

```bash
# 1. snapshot the current layers:
docker image inspect --format '{{json .RootFS.Layers}}' dockerization/app:05-java | tr ',' '\n' | tail -5
# 2. now edit the message in apps/java/src/main/java/demo/HelloController.java
# 3. rebuild and snapshot again:
make 05
docker image inspect --format '{{json .RootFS.Layers}}' dockerization/app:05-java | tr ',' '\n' | tail -5
```

## What to observe

- `make compare`: **236 MB** (alpine JRE), **247 MB** (distroless — it is
  based on Debian, so it is a little larger, but it has no shell), **89 MB**
  (jlink). Step 04 was ~360 MB. All three variants have the same behavior;
  they differ in size and in how easy they are to debug.
- In the layer-digest test, only the **last** digest changed. All other
  layers, including the large dependency layer, are byte-identical. A
  registry push or pull sends only the small changed layer (step 09 shows
  this).
- `docker run --rm --entrypoint sh dockerization/app:05-java-distroless`
  fails with `executable file not found`: distroless has no shell. This is
  intentional.

## Why it matters in production

- Use the alpine JRE if people must open a shell in containers. Use
  distroless when logs, metrics, and traces give you all the debug data that
  you need (step 22 shows how to debug without a shell).
- With layered jars, each deploy sends ~300 KB to each node, not 20 MB. On
  many nodes, this makes rollouts faster and less expensive.

Next: [06 — security](../06-security/README.md): stop running as root, pin
base images by digest, and see how secrets get into `docker history`.
