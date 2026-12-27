# 22 — Debugging a shell-less image

## What this is

This step has no new Dockerfile. It debugs step 05's **distroless** variant.
This image has no shell, no `ls`, no `curl`: only the JVM and your jar. An
attacker who gets in has no tools. But *you* also have no tools, so
`docker exec … sh` does not work. Instead, you start a temporary container
with tools that *shares the namespaces of the target container*.
`kubectl debug` uses the same method in Kubernetes.

## Try it

```bash
make 22          # builds the distroless variant (dockerization/app:05-<lang>-distroless)

docker run --rm -d --name app -p 8080:8080 \
  --label tutorial=dockerization dockerization/app:05-java-distroless
sleep 12

# The usual way does not work — there is no shell:
docker exec app sh          # → exec: "sh": executable file not found in $PATH

# Start a netshoot container that shares the app's PID and network namespaces.
# netshoot has the tools; the target has the process and the port:
docker run --rm --pid container:app --network container:app \
  --label tutorial=dockerization nicolaka/netshoot \
  sh -c 'ps -o pid,args | grep [j]ava; curl -s localhost:8080/hello'

# Copy files out to examine them — docker cp needs no shell:
docker cp app:/app ./app-contents && ls app-contents

docker rm -f app && rm -rf app-contents
```

## What to observe

- `docker exec app sh` fails with `"sh": executable file not found`: there
  is no shell in the image. Note: `docker run … distroless sh` gives a
  different error (`Unable to access jarfile sh`). The entrypoint is `java`,
  so `sh` becomes a *jar name*. To test for a shell with `docker run`, use
  `--entrypoint sh`.
- In the netshoot container, `ps` shows `1 /usr/bin/java -jar app.jar`. You
  see the target's processes because `--pid container:app` shares its PID
  namespace. `curl localhost:8080/hello` works because
  `--network container:app` shares its network namespace: *its* localhost is
  *your* localhost. The debug tools are in netshoot, not in the shipped image.
- `docker cp` copies files out of a running or stopped container without a
  shell. The Docker daemon reads the filesystem for you.

## Why it matters in production

- Distroless and `scratch` images continue steps 04–06: very few parts, and
  no shell for an attacker. The cost: you cannot debug with a shell in the
  container. Plan to use a debug container that shares the namespaces.
- Kubernetes has the same function: `kubectl debug -it <pod>
  --image=nicolaka/netshoot --target=<container>` adds a temporary container
  that shares the target's namespaces.
- Docker Desktop also has `docker debug <container>`, which opens a shell
  with tools next to a container that has no shell. It needs a
  recent Docker Desktop version.

This is the end of steps 19–22: test gates, memory limits, a cache for new
CI runners, and debugging without a shell. Your result to keep is still
`final/`. `make clean` removes everything that these steps made.
