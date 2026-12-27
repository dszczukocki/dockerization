# 14 — Image signing

## What this is

Step 11's SBOM and provenance tell what is *in* the image and how it was
*built*. But each person with push access to the registry can attach them
to an image. A signature answers a different question: is this the same
image that a trusted person approved? `cosign` signs the final image with a
key pair. It runs as a container; you install nothing. `cosign verify` fails
if the signature does not match, also when the same tag points to a
different image.

## Try it

```bash
make 14
```

This command pushes the final image to the local registry, makes a cosign
key pair, signs the image, and verifies it. The keys are kept in the
`dockerization-cosign-keys` volume, and `make 14` uses them again next time.

Now change the image: push a different image with the *same* tag, and
verify again:

```bash
docker pull alpine:3.23
docker tag alpine:3.23 localhost:5001/hello:signed-java
docker push localhost:5001/hello:signed-java

docker run --rm --network host --label tutorial=dockerization \
  -v dockerization-cosign-keys:/keys -w /keys \
  cgr.dev/chainguard/cosign:latest verify --key cosign.pub localhost:5001/hello:signed-java; echo "exit=$?"
```

## What to observe

- The first `verify` (in `make 14`) shows `The signatures were verified
  against the specified public key` and the signed digest. This proves that
  the private key that matches `cosign.pub` signed this digest.
- After the change: `Error: no signatures found`, exit code **10**. The tag
  now points to the `alpine` digest, not to the signed digest. cosign does
  not trust the tag; it looks for a signature for the *current* digest, and
  there is none.
- The result is the same if an attacker, a compromised CI job, or a
  teammate pushed the tag again. `verify` does not know who did it.
- The cosign container uses `--network host`, so it can connect to
  `localhost:5001`. The step 08 builder uses host networking for the same
  reason.

## Why it matters in production

- An admission controller can run `cosign verify` before a pod starts. Then
  the cluster runs only images that your CI signed.
- In this tutorial, the private key is a local file with no password. In
  production, use keyless signing (short-lived certificates from an OIDC
  identity, with Sigstore Fulcio and Rekor) or a key in a KMS. Then there is
  no key file that an attacker can steal.
- Use signatures together with digest pins (step 06). Then the image cannot
  change between "approved" and "running" without a failed verification.

Next: [15 — compose](../15-compose/README.md): run the image with a
database, start it only when the database is healthy, and keep the data.
