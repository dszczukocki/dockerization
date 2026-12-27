# 15 — Compose: more than one container

## What this is

This step has no new Dockerfile. It runs the image from `final/` together
with a Postgres database. Until now, you typed `docker run` flags by hand
(`-p`, `--memory`, `--read-only`, `--tmpfs`). `compose.yaml` keeps such
settings in one file in your repository. This file sets `ports:` and
`mem_limit:`. It also defines the services, **the network that they use**,
and the start sequence (the app starts only when the database is healthy).

The demo app does not use the database. The step shows only the setup.

## Try it

```bash
make 15                       # builds final-java, then `compose up -d` (APP=node also works)

docker compose -f steps/15-compose/compose.yaml ps          # both services + health
curl -s localhost:8080/hello                                # the app, through its published port
```

Networking:

```bash
# `up` made a private bridge network for the project; both services are on it
docker network ls --filter label=tutorial=dockerization
docker network inspect dockerization_default \
  --format '{{range .Containers}}{{.Name}} {{.IPv4Address}}{{println}}{{end}}'

# service name → container IP, from Docker's DNS server at 127.0.0.11
docker exec dockerization-app-1 getent hosts db
docker inspect dockerization-db-1 \
  --format '{{json .NetworkSettings.Networks.dockerization_default.DNSNames}}'

# the db port is open *on the network*, but it is not published to your computer
docker exec dockerization-app-1 nc -z -w2 db 5432 && echo "db:5432 reachable"
curl --max-time 3 localhost:5432 || echo "not published — good"

# localhost in a container is that container only: no database on the app's localhost
docker exec dockerization-app-1 nc -z -w2 127.0.0.1 5432 || echo "refused — good"

# a container that is not on the network cannot find `db`
docker run --rm --label tutorial=dockerization alpine:3.23 getent hosts db || echo "no DNS"
docker run --rm --label tutorial=dockerization --network dockerization_default \
  alpine:3.23 getent hosts db
```

Persistence — write a row, stop the stack (keep the volume), start it again:

```bash
docker exec dockerization-db-1 psql -U postgres \
  -c "CREATE TABLE note(msg text); INSERT INTO note VALUES ('survives a restart');"
docker compose -f steps/15-compose/compose.yaml down        # no -v: keep the volume
make 15
docker exec dockerization-db-1 psql -U postgres -tAc "SELECT msg FROM note;"

docker compose -f steps/15-compose/compose.yaml down -v      # -v also removes the data
```

## What to observe

- Compose made `dockerization_default`, a **user-defined bridge** network
  with a private subnet. Only the two containers have an address on it.
- `getent hosts db` gives the db container's IP. Docker's DNS server finds
  each container by its **service name** (`db`) and by its container name.
  Thus, `DB_HOST: db` needs no IP address, and it continues to work when a
  new `up` gives different addresses.
- `nc db 5432` works, but `curl localhost:5432` fails: **`ports:` is only
  for traffic from your computer to a container.** Containers on the same
  network use the container port directly. `compose ps` shows
  `0.0.0.0:8080->8080/tcp` for the app and only `5432/tcp` for db.
- `localhost` in a container is that container. From `app`,
  `127.0.0.1:5432` is refused. (The `HEALTHCHECK` in the image calls
  `127.0.0.1:8080` because it checks its own container.)
- The `alpine` container without `--network` is on Docker's *default*
  bridge. It has **no name resolution for containers** (external names still
  resolve): `db` is not found. On
  `dockerization_default`, the same command finds it.
- The `up` output shows the sequence: `db … Waiting → Healthy`, *then*
  `app … Started`. The db `healthcheck:` (`pg_isready`) and
  `condition: service_healthy` do this. You need no `sleep` and no retry loop.
- `/hello` shows `maxHeapMb: 371`, not `5880`. `mem_limit: 512m` sets the
  container limit, and `MaxRAMPercentage` (step 07) uses 75% of it. Without
  the limit, the JVM uses the memory of the whole Docker VM.
- The row is still there after `down` + `up` (named volume). After
  `down -v`, it is gone. The data is in the volume, not in the container.

## Why it matters in production

- Service names work the same on each laptop and in CI: no IP addresses,
  no `/etc/hosts` changes. Kubernetes Services work the same way.
- Do not publish the database port. Publish only the ports that users
  outside Docker must use.
- Use separate networks (a `frontend` for the proxy and app, a `backend`
  for the app and db) so that an attacker in the proxy cannot get to the db.
- `condition: service_healthy` stops the app from failing at each deploy
  because the database is not ready.

Next: [16 — read-only root filesystem](../16-readonly/README.md): make the
full filesystem read-only, not only the app's own files.
