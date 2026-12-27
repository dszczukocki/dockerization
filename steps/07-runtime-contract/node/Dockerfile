# Two changes vs step 06, both about how the container BEHAVES in a fleet:
#  1. HEALTHCHECK — the orchestrator learns "running" is not "working".
#  2. Container-sized memory — V8's heap is capped to fit the container's
#     limit, not sized from whatever the host has.
# (The exec-form ENTRYPOINT has been here since step 04 — this step's README
#  finally shows what it buys you: graceful shutdown on SIGTERM.)

FROM node:24@sha256:392e1e23f34da768d8d1f4e502b64f200d3be3465934d4b7930f57d7e2fc1989 AS build

WORKDIR /app

COPY package*.json ./
RUN npm ci --omit=dev

COPY src ./src

FROM node:24-alpine@sha256:a0b9bf06e4e6193cf7a0f58816cc935ff8c2a908f81e6f1a95432d679c54fbfd

ENV NODE_ENV=production

WORKDIR /app

COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/package.json ./package.json
COPY --from=build /app/src ./src

USER node

EXPOSE 8080

# Old-space heap = ~75% of the 256 MB limit this tutorial runs with (headroom
# for buffers, sockets, code). Unlike the JVM's MaxRAMPercentage there is no
# stable percentage flag — size it alongside your --memory limit.
ENV NODE_OPTIONS="--max-old-space-size=192"

# Note: docker/compose honor this; Kubernetes ignores it (uses its own probes).
HEALTHCHECK --interval=5s --timeout=3s --start-period=20s --retries=3 \
  CMD wget -qO /dev/null http://127.0.0.1:8080/health || exit 1

ENTRYPOINT ["node", "src/server.js"]
