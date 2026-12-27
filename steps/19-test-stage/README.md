# 19 — The test stage: the image is your gate

## What this is

The earlier steps made the image small, safe, and reproducible. But no step
checked that the code *works*. This step runs the unit tests **inside the
Docker build**. If a `RUN` command fails, `docker build` fails. Thus, if a
test fails, **there is no image** to tag, push, or deploy.

Why not a separate `mvn test` step in CI? Because with the tests in the
Dockerfile, each machine that runs `docker build` does the same check: your
laptop, CI, and the computer of a teammate. Nobody can forget it.

The Dockerfile has a `base` stage and then three stages:

- **`test`** — runs only `mvn test` and makes no runtime image. In CI,
  `docker build --target test …` stops here. It is a fast first check.
- **`build`** — runs `mvn package`, which also runs the tests, and then
  makes the jar. The runtime image copies files `--from=build`, so **this**
  stage stops `make 19` when a test fails.
- **runtime** — the same small final image as in `final/`.

Important: `make 19` **does not run the `test` stage**. Docker builds only
the stages that the final stage needs, and the runtime stage needs `build`,
not `test`. The tests still run, in `mvn package`. The `test` stage is only a
fast path for CI. (To use this in your project, remove `-DskipTests` from
the `mvn package` line in `final/`.)

## Try it

```bash
make 19            # full build: mvn package runs the tests, then the image is built (APP=node also works)

# the fast CI check — only the tests, no runtime image:
docker build --label tutorial=dockerization --target test -f steps/19-test-stage/java/Dockerfile apps/java

# a failed test. Dockerfile.failing adds a test that always fails, *inside
# the build* (your source files do not change):
docker build --label tutorial=dockerization -f steps/19-test-stage/java/Dockerfile.failing apps/java ; echo "exit: $?"
```

Node has the same structure, with node's built-in test runner (`node --test`):

```bash
docker build --label tutorial=dockerization -f steps/19-test-stage/node/Dockerfile.failing apps/node ; echo "exit: $?"
```

## What to observe

- `make 19` shows `built dockerization/app:19-java`, but only because
  `mvn package` ran the tests first and they passed. If a test fails, this
  line does not appear.
- `--target test` takes **~3 s** and makes no runtime image (only an
  untagged test-stage image). CI can run it before the full build and push.
- The `.failing` build ends with `exit: 1` and
  `process "…mvn test" did not complete successfully: exit code: 1`.
  **No image is made**, so there is nothing to `docker push`.
- The tests do not make the image larger: `spring-boot-starter-test` has
  `scope=test`, and the tests run in build stages. `make compare` shows the
  runtime image at **236 MB** (156 MB for node), the same as `final/`.

## Why it matters in production

- "Did the tests run?" is not a rule that people must remember. If an image
  exists, its tests passed.
- One Dockerfile does the same check on each machine. Nobody can forget
  `mvn test`, and nobody can turn it off in CI by mistake.
- With the separate `test` target, a pipeline can **fail fast** (in
  seconds) before the slow full build and push. Add it to step 18's
  pipeline.

Next: [20 — OOM under a memory limit](../20-oom/README.md): see the kernel
stop a container with exit code 137, and fix it with step 07's heap setting.
