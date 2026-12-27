# 12 — Dockerfile linting

## What this is

This step has no new Dockerfile. `hadolint` reads the *text* of a
Dockerfile and finds bad practices before you run `docker build`. It runs as
a container; you install nothing. Here, it checks step 01's Dockerfile and
the final Dockerfile.

## Try it

```bash
make 12
```

Lint anything else the same way:

```bash
bash scripts/lint.sh steps/04-multi-stage/java/Dockerfile
```

## What to observe

- **Step 01: 1 finding. Final: 2 findings.** More steps do not always give
  fewer warnings. Step 04 (multi-stage, exec-form `ENTRYPOINT`) has **0**
  findings; check it with the command above.
- Step 01's warning, `DL3025 Use arguments JSON notation for CMD and
  ENTRYPOINT arguments`, is a real problem. The shell-form
  `CMD java -jar target/app.jar` makes `/bin/sh` PID 1, so java does not
  get `SIGTERM`. Step 07 showed this problem.
- The final Dockerfile has two known findings.
  `DL3025` is about the `HEALTHCHECK` line `CMD wget ... || exit 1`: the
  `||` needs a shell, so the JSON form is not a good option here.
  `DL3066 Non-numeric user-id` wants a number instead of the name in
  `USER app` (step 06). This is important in Kubernetes: with
  `runAsNonRoot: true` (the "restricted" standard), a pod with a user *name*
  does not start, because the kubelet cannot verify that the user is not
  root. Use a numeric UID in `USER`, or set `runAsUser` in the pod.
  To accept a finding, add `# hadolint ignore=DL3025` on the line above the
  instruction. Do not turn off the check for all files.
- A linter reads text. It cannot tell if the multi-stage build (step 04) or
  the digest pins (step 06) are correct; a person must review those. A
  linter finds common mistakes fast, in CI, before the slower scan (step 10)
  and before a person reviews the change.

## Why it matters in production

- `hadolint` in a pre-commit hook or in CI finds the shell-form
  `CMD`/`ENTRYPOINT` mistake before it gets to production.
- Do not fix each finding without thought. Fix real bugs (for example,
  shell-form entrypoints). For a finding that you accept, add an inline
  ignore and a comment that tells why.

Next: [13 — Capabilities](../13-capabilities/README.md): what the container
can do while it runs.
