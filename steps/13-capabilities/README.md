# 13 — Dropping capabilities, blocking privilege escalation

## What this is

Step 06 made the *app* run as a non-root user. Step 07 ran the container with
a read-only filesystem and a memory limit. But by default, each container
also has a set of Linux *capabilities* (`CHOWN`, `NET_RAW`, `SETUID`,
`FOWNER`, ...). They let a root process do special operations. A web app
does not need them. Two run-time flags remove this risk:

- `--cap-drop=ALL` removes all capabilities.
- `--security-opt no-new-privileges` stops a process from getting more
  privileges from a setuid/setgid program.

## Try it

```bash
make 13   # builds the final image

# baseline: Docker's default capability set
docker run --rm -d -p 8080:8080 --read-only --tmpfs /tmp \
  --name hello --label tutorial=dockerization dockerization/app:final-java
docker exec -u root hello sh -c 'touch /tmp/f && chown 1000:1000 /tmp/f; echo exit:$?'
docker stop hello

# hardened: no capabilities, no way to acquire new ones
docker run --rm -d -p 8080:8080 --read-only --tmpfs /tmp \
  --cap-drop=ALL --security-opt no-new-privileges \
  --name hello-hardened --label tutorial=dockerization dockerization/app:final-java
until curl -sf localhost:8080/actuator/health >/dev/null; do sleep 1; done   # wait until the app starts
curl localhost:8080/actuator/health
docker exec -u root hello-hardened sh -c 'touch /tmp/f && chown 1000:1000 /tmp/f; echo exit:$?'
docker stop hello-hardened
```

## What to observe

- Default: `chown` as root in the container works — `exit:0`. The container
  has `CAP_CHOWN`, although the app does not use it.
- Hardened: the same command fails — `chown: Operation not permitted`,
  `exit:1`. `--cap-drop=ALL` removed the capability. `-u root` does not
  help, because the capabilities are removed for all processes in the
  container, also for root.
- `/actuator/health` returns `{"status":"UP"}` in the hardened container.
  The app does not use `CAP_CHOWN`, `CAP_NET_RAW`, or the other default
  capabilities. Thus, you remove risk and the app continues to work.
- You can add `--cap-drop=ALL --security-opt no-new-privileges` to the
  step 07 command. The health check, graceful shutdown, and heap size
  continue to work.

## Why it matters in production

- If an attacker gets code execution in the app, the process cannot `chown`
  files, cannot use raw sockets, and cannot change its user ID (no `SETUID`).
  The kernel refuses these operations.
- `--security-opt no-new-privileges` blocks the setuid/setgid path: without
  it, a program with the `SUID` bit or file capabilities can give a process
  more privileges again.
- The CIS Docker Benchmark and the Kubernetes "restricted" Pod Security
  Standard check for the same settings. In a pod's `securityContext`, they
  are `capabilities.drop: ["ALL"]` and `allowPrivilegeEscalation: false`.

Next: [14 — Image signing](../14-signing/README.md): prove that an image is
the same image that you approved.
