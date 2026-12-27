# 02 — Build context and `.dockerignore`

## What this is

`docker build` first *sends the build context* (the directory that you give
it) to the daemon. Then `COPY . .` puts all of that directory into the image.
Real repositories contain files that must not go into an image: build
output, `.git`, IDE files, test fixtures, `.env` files. A `.dockerignore`
file tells Docker which files to leave out of the context.

## Try it

The app directory is clean. First, make it look like a real project: add
64 MB of junk (to simulate fixtures, logs, and similar files):

```bash
mkdir -p apps/java/junk
dd if=/dev/zero of=apps/java/junk/fixtures.bin bs=1048576 count=64

make 01           # rebuild the naive image with the junk present
make compare      # 01-java just grew by ~64 MB
```

In the build output, find the line `transferring context: ~67MB`. Docker sent
the junk to the daemon, *and* `COPY . .` put it into a layer. Now add the
`.dockerignore` file and build step 02:

```bash
cp steps/02-build-context/java/dockerignore apps/java/.dockerignore
make 02
make compare
```

## What to observe

- Build output now says `transferring context:` a few **KB**, not 67 MB.
- `make compare`: `02-java` is ~64 MB smaller than the junk-laden `01-java`.
- Proof the junk is really absent:
  `docker run --rm dockerization/app:02-java ls /app` — no `junk/`.

Do not remove the junk or the `.dockerignore`. All later steps build with
them, which shows that the ignore file continues to work. `make clean`
removes both.

The `.dockerignore` file must be in the root of the build context
(`apps/java/`), not next to the Dockerfile.

## Why it matters in production

- A `COPY . .` can copy secrets from `.env` files or `.git` history into the
  image. `.dockerignore` is your first security control.
- Docker sends the context on *each* build. A large context makes each CI
  build slower before the first instruction starts.

Next: [03 — layer caching](../03-layer-caching/README.md): the change that
saves the most build time in this tutorial.
