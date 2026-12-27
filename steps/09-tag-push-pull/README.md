# 09 — Tags, push, pull, digests

## What this is

This step has no new Dockerfile. It is about what occurs *after* the build.
You get a real registry on `localhost:5001` (a `registry:2` container;
`make clean` removes it). With it, you tag, push, remove, pull, and pin an
image by digest.

## Try it

```bash
make 09      # starts the local registry

# A tag is just a name. One image, three names:
docker tag dockerization/app:07-java localhost:5001/hello:1.0.0
docker tag dockerization/app:07-java localhost:5001/hello:1.0
docker tag dockerization/app:07-java localhost:5001/hello:latest

docker push localhost:5001/hello:1.0.0
docker push localhost:5001/hello:1.0     # watch: "Layer already exists" ×N
docker push localhost:5001/hello:latest

# the registry API is plain HTTP:
curl -s localhost:5001/v2/_catalog
curl -s localhost:5001/v2/hello/tags/list

# remove the local tag, then pull it again from the registry. (Other tags
# still use the same layers, so Docker downloads nothing new.)
docker rmi localhost:5001/hello:1.0.0
docker pull localhost:5001/hello:1.0.0

# a digest always identifies the same contents — pull by digest:
docker buildx imagetools inspect localhost:5001/hello:1.0.0   # line "Digest: sha256:…"
REF=$(docker image inspect --format '{{index .RepoDigests 0}}' localhost:5001/hello:1.0.0)
echo "$REF"                     # localhost:5001/hello@sha256:…
docker pull "$REF"
```

Now see the layered jar from step 05 in a real push. Change the message in
`apps/java/src/main/java/demo/HelloController.java`, then:

```bash
make 07
docker tag dockerization/app:07-java localhost:5001/hello:1.0.1
docker push localhost:5001/hello:1.0.1
```

## What to observe

- The push of the second tag sends **zero layers**. A registry stores each
  layer only once; a tag is only a name that points to an image. Thus, a
  new tag on a tested image for a release is fast and safe.
- The push of `1.0.1` after a code change sends **one small layer**. All
  other lines show `Layer already exists`. This is the result of the layers
  from step 05.
- `latest` is not special. It is only the default tag name, and it moves
  each time that someone pushes it. Deploy by a version tag that you do not
  change or, better, by digest.

## Why it matters in production

- If you deploy `:latest`, you cannot know which code runs, you cannot roll
  back reliably, and two nodes can run different code with the same name.
- A good scheme: CI pushes a `<git-sha>` tag, people promote a release with
  a version tag (`1.4.2`), and the platform pins the digest.

Next: [10 — scanning](../10-scanning/README.md): the CVE bill for step 01,
itemized.
