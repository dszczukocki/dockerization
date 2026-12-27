# 11 — SBOM and provenance

## What this is

In step 10, a scanner examined the image to find what is in it. Here, the
build itself records two things:

- an **SBOM** (software bill of materials): the list of packages in the image;
- **provenance**: how the image was built (source, builder, parameters).

BuildKit attaches both to the image as *attestation manifests*. The
registry stores them next to the image.

## Try it

```bash
make 11
```

This command builds the final image with `--sbom=true --provenance=mode=max`,
pushes it to the local registry, and shows the list of manifests. Then look
at the details:

```bash
docker buildx imagetools inspect localhost:5001/hello:supply-chain \
  --format '{{ json .SBOM.SPDX.packages }}' | head -80

docker buildx imagetools inspect localhost:5001/hello:supply-chain \
  --format '{{ json .Provenance }}'
```

## What to observe

- The manifest list shows the platform image **and attestation manifests**
  (platform `unknown/unknown`). The SBOM and provenance are *in the
  registry, next to the image*, not in a document that can become old.
- The SBOM lists packages and their versions: alpine libraries, the JRE, and
  the jars of your app.
  A scanner or an auditor needs this list. The build makes it at the moment
  when it is sure to be correct.
- The provenance records the Dockerfile, the build arguments, and the
  builder. It tells where the image came from.

## Why it matters in production

- To answer "Which of our 400 images contain version X of a library?", you
  query the registry. You do not scan all images again.
- Image signatures (step 14) and deploys by digest (step 09) let a cluster
  run only images that your CI built from your repository.

Next: [12 — linting](../12-linting/README.md): find Dockerfile mistakes
before the build starts.
