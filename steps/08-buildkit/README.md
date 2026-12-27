# 08 — BuildKit: cache mounts, secret mounts, multi-arch

## What this is

Three BuildKit features:

- **Cache mounts** — a build cache that stays when a layer changes. In step
  03, the layer sequence protects the dependency download. But if one line in
  `pom.xml` changes, Maven downloads *everything* again. A cache mount keeps
  `~/.m2` between builds, so Maven downloads only the new files.
- **Secret mounts** — credentials that a build can use but that are never
  stored in a layer.
- **Multi-arch builds** — one tag that runs on amd64 and arm64.

## Try it

```bash
make 08
```

**Cache mount** — make the dependency layer invalid on purpose. In
`apps/java/pom.xml`, change the project `<version>1.0.0</version>` to
`1.0.1`. Then:

```bash
make 08     # look at the mvn step: seconds, no full download
make 03     # the same change with step 03's Dockerfile: full download
```

You can keep the new version; later steps do not use it (the jar name is
always `app.jar`).

**Secret mount** — the fix for the leak in step 06. `--progress=plain`
shows the output of each `RUN`:

```bash
docker build --label tutorial=dockerization --progress=plain \
  --secret id=deploy_token,src=steps/08-buildkit/java/fake-token.txt \
  -t dockerization/app:08-java-secret \
  -f steps/08-buildkit/java/Dockerfile.secret apps/java

docker history --no-trunc dockerization/app:08-java-secret | grep fake-deploy-token || echo "token not in history"
```

**Multi-arch** — uses the tutorial's builder. `builder.sh ensure` also
starts the local registry on `localhost:5001` (step 09 explains registries):

```bash
bash scripts/builder.sh ensure
docker buildx build --builder dockerization-builder \
  --platform linux/amd64,linux/arm64 \
  -f steps/08-buildkit/java/Dockerfile \
  -t localhost:5001/hello:multi --push apps/java

docker buildx imagetools inspect localhost:5001/hello:multi
```

## What to observe

- After the `pom.xml` change, the `mvn package` step of `make 08` takes
  seconds. With step 03's Dockerfile, Maven downloads all dependencies again.
- The build log shows the size of the secret in bytes, so the build could
  read it. But `docker history` does not contain it. The step 06 image keeps
  its secret permanently; this image never stored it.
- `imagetools inspect` shows **two platform manifests** (`linux/amd64` and
  `linux/arm64`) for one tag. It also shows `unknown/unknown` entries: these
  are attestations (step 11). Because of `--platform=$BUILDPLATFORM`, Maven
  compiled only once.
- Docker Desktop can emulate the other CPU architecture. On Linux Docker
  Engine, `docker buildx ls` shows which platforms your builder supports.

## Why it matters in production

- With a large dependency tree, cache mounts can make a CI build take 30
  seconds instead of 5 minutes.
- Secrets in `ARG` are a frequent finding in image audits.
  `--mount=type=secret` is the correct solution.
- Many laptops (Apple silicon) and cloud nodes (for example, AWS Graviton)
  use arm64. Teams expect images for both architectures.

Next: [09 — tag, push, pull](../09-tag-push-pull/README.md): what a registry
stores.
