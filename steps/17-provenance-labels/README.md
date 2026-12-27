# 17 — Provenance labels: which commit is this?

## What this is

You can scan (10), attest (11), and sign (14) an image. But if you see a
running container, can you tell *which source code it came from*? Standard
**OCI image labels** answer this. The final Dockerfile sets the labels
`org.opencontainers.image.revision`, `.source`, and `.created`. Their values
come from git at build time, through `--build-arg`. You need no new tool:
`docker inspect` shows which commit is in production.

## Try it

```bash
make 17      # builds the final image with the git commit, source, and date as build args

# read the labels from the image:
docker image inspect dockerization/app:final-java \
  -f '{{range $k,$v := .Config.Labels}}{{$k}}={{$v}}{{"\n"}}{{end}}' | grep opencontainers

# compare with the real HEAD:
git rev-parse --short HEAD

# a build without the build args also works (the values are "unknown"):
docker build -q --label tutorial=dockerization -f final/java/Dockerfile \
  -t dockerization/app:17-java-bare apps/java
docker image inspect dockerization/app:17-java-bare -f '{{.Config.Labels}}'
docker rmi dockerization/app:17-java-bare
```

## What to observe

- `org.opencontainers.image.revision` is the same as
  `git rev-parse --short HEAD`. The image tells which commit it came from.
  If you build again after a new commit, the label changes.
- The `ARG` and `LABEL` instructions are **at the end** of the Dockerfile.
  If a new commit does not change the app code, only the metadata at the
  end changes. All `COPY` layers above come from the cache, so `make 17`
  takes seconds.
- The build without `--build-arg` also works and shows `revision=unknown`.
  The default values let you build the Dockerfile without CI.
- Registries also read these `org.opencontainers.image.*` keys. For example,
  if you push to GHCR with a correct `source` label, GitHub links the
  package to the repository. The `tutorial=dockerization` label is
  different: it is only for cleanup. `inspect` shows both.

## Why it matters in production

- During an incident, the first question is "what is this?" If the image
  tells its commit, you can run `git show` on it. You do not have to search
  CI logs.
- The provenance attestation in step 11 is for machines; it is complete but
  large. A `revision` label is fast for a person to read.
- In CI, the pipeline variables give these values (`${{ github.sha }}`,
  `GITHUB_SERVER_URL/GITHUB_REPOSITORY`). Step 18 shows this.

Next: [18 — CI capstone](../18-ci/README.md): run lint, build, scan, and sign
in one pipeline.
