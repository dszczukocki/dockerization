# 06 — Security: non-root, pinned digests, no leaked secrets

## What this is

Three rules for production images: run the app as a non-root user, pin base
images by digest (a tag can change, a digest cannot), and do not put secrets
in `ARG` or `ENV`.

## Try it

```bash
make 06

docker run --rm -d -p 8080:8080 --name hello --label tutorial=dockerization dockerization/app:06-java
until curl -sf localhost:8080/actuator/health >/dev/null; do sleep 1; done   # wait until the app starts
curl localhost:8080/hello        # "user" is no longer root
docker exec hello whoami
docker exec hello touch /app/pwned; echo "exit=$?"
docker stop hello
```

Now the bad example: a Dockerfile that uses a secret during the build in the
wrong way:

```bash
docker build --label tutorial=dockerization \
  --build-arg API_KEY=super-secret-123 \
  -t dockerization/app:06-java-leaky \
  -f steps/06-security/java/Dockerfile.leaky apps/java

docker history --no-trunc dockerization/app:06-java-leaky | grep -E 'API_KEY|DEPLOY_TOKEN'
docker image inspect --format '{{.Config.Env}}' dockerization/app:06-java-leaky
```

## What to observe

- `/hello` returns `"user":"app"`, `whoami` shows `app`, and the write to
  `/app` fails with `Permission denied` (`exit=1`). An attacker who gets
  control of the app does not get root in the container.
- **The leak**: `docker history` shows `API_KEY=super-secret-123` as plain
  text. Each person who can pull the image can read it. The `ENV` token is
  also visible. You cannot remove it later, because the history is part of
  the image. (Step 08 shows the correct way: `--mount=type=secret`.)
- The `FROM` lines now have `@sha256:...`. If you build again in a year, you
  get the same base image. To change the base image, change the digest in a
  pull request, and let CI scan the result first.

## Why it matters in production

- A non-root user is the easiest hardening for a container. OpenShift and
  Kubernetes clusters with the "restricted" Pod Security Standard do not
  run containers as root.
- A tag can be pushed again with different contents, by mistake or by an
  attacker. With a digest pin, your git history decides which base image you
  use, not the registry.

Next: [07 — the runtime contract](../07-runtime-contract/README.md):
health, signals, and memory limits.
