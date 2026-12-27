# Docker cheatsheet

The tutorial teaches *why*. This is the *what to type* companion — the
day-to-day commands, grouped by task. Examples use this repo's conventions:
images tagged `dockerization/app:<step>-<lang>`, the local registry on
`localhost:5001`, and the `tutorial=dockerization` label so cleanup can find
everything. `→` marks the step where a command is taught in depth.

## Images

```bash
docker images                              # list local images
docker images --filter label=tutorial=dockerization
docker image inspect dockerization/app:04-java          # full metadata (JSON)
docker image inspect -f '{{.Size}}' <image>             # one field, Go template
docker history dockerization/app:06-java                # layers + the command that made each  → 06
docker image ls --digests                  # show the content digest of each image  → 09
docker rmi <image>                         # remove an image
docker image prune                         # remove dangling (untagged) images
docker image prune -a                      # remove every image not used by a container
```

## Containers

```bash
docker run --rm dockerization/app:04-java              # run, auto-remove on exit
docker run -d --name app -p 8080:8080 <image>         # detached, named, port-mapped
docker run --rm -it --entrypoint sh <image>           # interactive shell (also if the image has an ENTRYPOINT)
docker ps                                  # running containers
docker ps -a                               # include stopped
docker logs -f app                         # follow logs
docker exec -it app sh                     # shell into a running container
docker exec app env                        # run a one-off command inside it
docker stop app                            # SIGTERM, then SIGKILL after grace period  → 07
docker kill app                            # SIGKILL immediately
docker rm app                              # remove a stopped container
docker rm -f app                           # force-remove a running one
docker stats                               # live CPU/mem/IO per container
docker inspect app                         # full runtime state (JSON)
docker inspect -f '{{.State.Health.Status}}' app       # HEALTHCHECK status  → 07
docker top app                             # processes inside the container
docker cp app:/path/file ./file            # copy files out of (or into) a container
docker stop $(docker ps -q)                # stop all running containers
docker container prune                     # remove all stopped containers
```

Useful `run` flags:

```bash
-e KEY=value                 # env var
--env-file .env              # env vars from a file
-v $PWD/data:/data           # bind mount (host path)   → Volumes
-v myvol:/data               # named volume mount
--memory 512m --cpus 1.5     # resource limits  → 07
--user 1000:1000             # run as a specific uid:gid  → 06
--read-only --tmpfs /tmp     # read-only root filesystem + writable /tmp  → 16
--cap-drop ALL               # drop all Linux capabilities  → 13
--security-opt no-new-privileges
--network host               # share the host network namespace
--restart unless-stopped     # restart policy for long-running services
--entrypoint sh              # override the image's ENTRYPOINT (debug a crashing start)
```

Publishing ports (`-p HOST:CONTAINER`, host side is what you hit):

```bash
docker run -p 8080:8080 <image>            # host 8080 → container 8080
docker run -p 9090:8080 <image>            # remap: host 9090 → container 8080
docker run -p 127.0.0.1:8080:8080 <image>  # bind to localhost only — plain -p exposes on 0.0.0.0
docker run -p 8080:8080/udp <image>        # UDP (default is tcp)
docker run -P <image>                      # publish every EXPOSEd port to a random host port
```

## Building

```bash
docker build -t myapp:dev .                            # build from ./Dockerfile
docker build -f path/to/Dockerfile -t myapp:dev ctx/   # explicit Dockerfile + context  → 02
docker build --no-cache -t myapp:dev .                 # ignore the layer cache  → 03
docker build --target builder -t myapp:build .         # stop at a named stage  → 04
docker build --build-arg VERSION=1.2 -t myapp:dev .    # pass a build ARG
docker build --pull -t myapp:dev .                     # re-pull base image even if cached
docker build --label tutorial=dockerization ...        # this repo labels every image
docker build --progress=plain ...                      # full, non-collapsed build log
```

BuildKit (secret & cache mounts, multi-arch) — `→ 08`:

```bash
# in the Dockerfile:
RUN --mount=type=cache,target=/root/.m2 mvn package    # cache survives cache-busts
RUN --mount=type=secret,id=npmrc npm ci                # secret never lands in a layer

docker build --secret id=npmrc,src=$HOME/.npmrc .      # feed the secret at build time
docker buildx build --platform linux/amd64,linux/arm64 -t myapp:dev .   # multi-arch
```

This repo needs a container-driver builder for multi-arch/SBOM/provenance
(the default builder can't do them here):

```bash
bash scripts/builder.sh ensure            # create/select dockerization-builder
docker buildx ls                          # list builders and their platforms
docker buildx use dockerization-builder
```

## Dockerfile instructions

The recipe. Each instruction that changes the filesystem adds a layer (`RUN`,
`COPY`, `ADD`); the rest just set metadata. Order matters for caching — put
what changes least at the top.

```dockerfile
FROM node:24-alpine AS build     # base image + optional stage name  → 04
ARG VERSION=dev                  # build-time var; not set at runtime (but visible in docker history)
ENV NODE_ENV=production          # runtime env var; persists in the image
WORKDIR /app                     # cd (creates the dir); use instead of `RUN cd`
COPY package*.json ./            # copy from context → image (cache-friendly: manifest first)  → 03
RUN npm ci                       # run a build command → new layer
COPY . .                         # copy the rest after deps
RUN npm run build

FROM node:24-alpine AS runtime   # second stage = slim final image (distroless: no shell, see 05)  → 05
WORKDIR /app
COPY --from=build /app/dist ./dist           # pull only artifacts from an earlier stage  → 04
COPY --chown=1000:1000 --chmod=755 file .    # set owner/mode; only for paths the app must write (06 keeps app files root-owned)
ENV PORT=8080
EXPOSE 8080                      # documentation only — does NOT publish; `-p` does that
USER 1000:1000                   # drop root for everything below  → 06
VOLUME /data                     # declare a mount point (anonymous vol if not overridden)
HEALTHCHECK --interval=10s --timeout=3s --start-period=20s \
  CMD wget -qO- localhost:8080/health || exit 1     # health probe  → 07
STOPSIGNAL SIGTERM               # signal sent on `docker stop` (default already SIGTERM)
LABEL org.opencontainers.image.source=https://...   # OCI metadata  → 17
ENTRYPOINT ["node", "dist/main.js"]   # the fixed command (exec form → PID 1, gets signals)  → 07
CMD ["--flag"]                   # default args (or the whole command if no ENTRYPOINT)
```

Three common mistakes that the tutorial shows:

- **`ENTRYPOINT` vs `CMD`** — `ENTRYPOINT` is the executable; `CMD` supplies
  default args appended to it (or is the whole command when there's no
  ENTRYPOINT). `docker run <img> foo` overrides `CMD`, not `ENTRYPOINT`.
- **Exec form `["a","b"]` vs shell form `a b`** — exec form runs the binary as
  **PID 1** so it receives `SIGTERM` and shuts down cleanly; shell form wraps
  it in `/bin/sh -c` which swallows the signal → slow, hard kills.  → 07
- **`COPY` vs `ADD`** — use `COPY`. `ADD` also auto-extracts local tarballs and
  fetches URLs. You rarely need this, and it can surprise you. **`ENV` vs `ARG`**: `ARG` is
  build-time only and doesn't persist; `ENV` is baked in and visible at runtime.
  Neither is a secret store — both show up in `docker history`.  → 06

## `.dockerignore`  → 02

Put it in the root of the **build context** (the directory that you give to
`docker build`), not necessarily next to the Dockerfile. It makes the context
that Docker sends to the daemon smaller, and it keeps junk out of
`COPY . .`. Patterns are relative to the context root. The rules are similar
to `.gitignore`, but not the same: a pattern without `**/` matches only at
the root (`*.log` does not match `logs/a.log`).

A comment must be on its own line that starts with `#`. Text after a pattern
on the same line is part of the pattern.

Allowlist style (the safest: new files cannot get in by mistake):

```gitignore
# ignore everything, then include only what the build needs
*
!pom.xml
!src/
```

Denylist style (block the usual problem files):

```gitignore
.git
# reinstalled inside the build stage anyway
node_modules
# build output
target
dist
build
# ** matches in all directories
**/*.log
**/.DS_Store
# never put secrets into a layer  → 06
.env
# the Dockerfile is not needed in the image
Dockerfile*
# include again a file below an ignored directory
!src/**/keep.txt
```

Gotchas: `*` matches in one path segment, `**` matches across segments, `!`
includes a file again (the sequence is important: a later pattern can ignore
it again). To check what Docker sends, read the "transferring context" size
in the build log.

## Tagging  → 09

A tag is a human-readable name that points to one image (its content
digest). A new tag copies the name, not the image data.

```bash
docker tag myapp:dev myapp:1.4.2                       # add a semver tag
docker tag myapp:dev localhost:5001/myapp:1.4.2        # add a registry-qualified tag
docker tag myapp:dev myapp:latest                      # `latest` is a convention, not "newest"

# Pin to an immutable digest instead of a mutable tag (reproducible pulls):
docker pull myapp@sha256:abcd...                       # the tag can move; the digest can't
```

## Pushing & pulling

Local registry (this repo runs `registry:2` on `localhost:5001`  → 09):

```bash
make registry-up                          # or: bash scripts/registry.sh up
docker tag myapp:dev localhost:5001/myapp:1.4.2
docker push localhost:5001/myapp:1.4.2
docker pull localhost:5001/myapp:1.4.2
curl -s localhost:5001/v2/_catalog                     # list repos in the registry
curl -s localhost:5001/v2/myapp/tags/list              # list tags for one repo
```

Remote registry (Docker Hub, GHCR, ECR, …):

```bash
docker login                              # Docker Hub
docker login ghcr.io                      # GitHub Container Registry (use a PAT as password)
docker login registry.example.com

docker tag myapp:1.4.2 ghcr.io/you/myapp:1.4.2
docker push ghcr.io/you/myapp:1.4.2
docker pull ghcr.io/you/myapp:1.4.2
docker logout ghcr.io
```

No registry handy? Move an image as a tarball (air-gapped hosts, CI artifacts):

```bash
docker save myapp:1.4.2 -o myapp.tar        # export image (all layers) to a tarball
docker save myapp:1.4.2 | gzip > myapp.tgz  # ...compressed
docker load -i myapp.tar                     # import it on the other machine
```

## Volumes

```bash
docker volume create mydata               # named volume, managed by Docker
docker volume ls                          # list volumes
docker volume inspect mydata              # where it lives on disk, labels, driver
docker volume rm mydata                   # remove one
docker volume prune                       # remove volumes no container references
docker volume prune -a                    # also remove named volumes

docker run -v mydata:/var/lib/data <image>            # mount a named volume
docker run -v $PWD/src:/app:ro <image>                # bind-mount host dir, read-only
docker run --mount type=volume,src=mydata,dst=/data <image>   # explicit --mount syntax
docker run --tmpfs /tmp <image>                       # ephemeral in-memory mount
```

Named volume vs bind mount: a **named volume** is Docker-managed storage that
outlives containers (databases, caches). A **bind mount** maps a host path
straight in (live source during dev). Anonymous volumes (`-v /data`) get a
random name and are easy to leak — prefer named ones.

## Networks

```bash
docker network ls                         # list networks (bridge/host/none + custom)
docker network create appnet              # user-defined bridge — containers resolve each other by name
docker run -d --network appnet --name db -e POSTGRES_PASSWORD=dev postgres
docker run -d --network appnet --name api myapp       # `api` can reach `db` at host `db`
docker network inspect appnet             # connected containers, subnet, gateway
docker network connect appnet somecontainer
docker network rm appnet
```

**Container → container**: put them on the same user-defined bridge and they
resolve each other by **container name** (Docker's embedded DNS). The default
`bridge` network has *no* name resolution for containers (external names
still resolve). There you need the old `--link` option or IP addresses, so
always create a network:

```bash
# with db and api from the block above, both on appnet:
# from inside api, the hostname is the other container's --name:
docker exec api nc -z -w2 db 5432 && echo "db reachable"
docker run -d --network appnet --name api2 --network-alias backend myapp   # extra DNS name `backend`
```

Key points: use the **container/service port** (`db:5432`), *not* the
published host port — `-p` only matters for host→container traffic. In Compose
the service name is the hostname automatically (`api` reaches `db` at `db`), on
a shared default network. Containers with **no** `--network` share the default
`bridge` and can only talk by IP.

Reach the **host** from inside a container via `host.docker.internal` — the
special DNS name that resolves to the host machine (use it to call an app,
DB, or dev server running on your laptop, not in Docker):

```bash
# Docker Desktop (macOS/Windows): host.docker.internal works out of the box
docker run --rm curlimages/curl host.docker.internal:8080/hello   # call a host app

# from a shell inside a running container:
docker exec -it app sh -c 'wget -qO- host.docker.internal:8080/hello'

# Linux daemon: the name isn't built in — add the mapping explicitly
docker run --rm --add-host host.docker.internal:host-gateway \
  curlimages/curl host.docker.internal:8080/hello
```

Use it to point a containerized app at a service on the host — e.g. a
`SPRING_DATASOURCE_URL=jdbc:postgresql://host.docker.internal:5432/db` or
`-e API_BASE=http://host.docker.internal:3000`. The reverse (host → container)
is just the published port: `localhost:<hostport>` from `-p hostport:8080`.

## Inspecting & debugging

```bash
docker logs --tail 100 -f app             # last 100 lines, then follow
docker logs --since 5m --timestamps app   # only the last 5 min, with timestamps
docker exec -it app sh                    # get a shell (distroless images have none  → 05)
docker inspect -f '{{json .Config.Env}}' app          # env the container sees
docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' app   # IP on each network
docker inspect -f '{{.State.ExitCode}} {{.State.OOMKilled}} {{.State.Status}}' app
                                          # why it died: exit code, OOM-killed?, state  → 20
docker diff app                           # files changed vs the image
docker port app                           # published port mappings
docker stats --no-stream                  # one-shot CPU/mem snapshot (vs the live stream)
docker ps -s                              # + writable-layer size per container
docker events --filter label=tutorial=dockerization   # live stream of daemon events
docker system df                          # disk used by images/containers/volumes/cache
docker system df -v                       # ...broken down per object
```

Debugging a container with no shell (distroless/scratch): run a throwaway
toolbox sharing its namespaces —  → 22

```bash
docker run --rm -it --pid container:app --network container:app nicolaka/netshoot
```

## Supply chain: scan, SBOM, sign  → 10, 11, 14

```bash
bash scripts/scan.sh dockerization/app:final-java      # Trivy CVE scan (repo wrapper)  → 10
docker buildx build --sbom=true --provenance=true ...  # attach SBOM + provenance at build  → 11
docker scout sbom <image>                              # list packages (Docker Scout, if available)
docker scout cves <image>                              # CVE scan (Docker Scout, if available)
bash scripts/sign.sh java                              # cosign sign + verify (arg is the lang)  → 14
bash scripts/lint.sh path/to/Dockerfile                # hadolint in a container  → 12
```

## Cleanup

```bash
docker system prune                        # dangling images, stopped containers, unused networks
docker system prune -a --volumes           # ...also unused images AND volumes (aggressive)
docker container prune                     # stopped containers only
docker builder prune                       # build cache

# This repo — remove only what the tutorial made, with printed proof:
make clean
bash scripts/cleanup.sh --all -y          # also drops pulled base images, no prompts

# Remove everything with the tutorial label, by hand:
docker ps -aq  --filter label=tutorial=dockerization | xargs -r docker rm -f
docker images -q --filter label=tutorial=dockerization | xargs -r docker rmi -f
```

## Compose (quick reference)  → 15

Step 15 uses Compose. In this repo, add `-f steps/15-compose/compose.yaml`
to each command:

```bash
docker compose up -d                      # start the stack in the background
docker compose up --build                 # rebuild images first (only services with `build:`; step 15 has none)
docker compose ps                         # status of the stack's services
docker compose logs -f app                # follow one service's logs
docker compose exec app sh                # shell into a service
docker compose down                       # stop and remove containers + networks
docker compose down -v                    # ...also remove named volumes
```

## Go-template `--format` snippets

`docker inspect`, `ps`, and `images` all take `--format` / `-f` with Go
templates — handy for scripting without `jq`:

```bash
docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'
docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}'
docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' app
docker inspect -f '{{.State.Health.Status}}' app
```
