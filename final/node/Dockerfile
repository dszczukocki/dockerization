# The reference Dockerfile: every technique from the tutorial, applied.
# Each line's comment names the step that earned it a place here.
# Copy this into real projects and adjust; nothing here is decorative.

# (06) Bases pinned by digest — the registry can't change what you build on.
# (08) Install once on the native architecture; pure-JS deps are portable
#      (native addons are not — drop $BUILDPLATFORM if you have any).
FROM --platform=$BUILDPLATFORM node:24@sha256:392e1e23f34da768d8d1f4e502b64f200d3be3465934d4b7930f57d7e2fc1989 AS build

WORKDIR /app

# (02) A .dockerignore next to the context keeps junk out of COPY.
# (03) Manifest before code: src/ edits never re-run the install.
COPY package*.json ./

# (04) Production deps only — dev tooling never ships.
# (08) Persistent download cache, independent of layer invalidation.
RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev

COPY src ./src

# ---------------------------------------------------------------------------
# (04) Runtime stage: no npm, no toolchain, no junk ships to production.
# (05) Slim alpine base. Alternative: distroless (smaller surface, no shell,
#      no npm) — step 05's variant B.
FROM node:24-alpine@sha256:a0b9bf06e4e6193cf7a0f58816cc935ff8c2a908f81e6f1a95432d679c54fbfd

ENV NODE_ENV=production

WORKDIR /app

# (05) Most stable layer first: a code change re-uploads a few KB, not the
#      whole dependency tree.
# (06) Files stay root-owned: the app can read itself, not rewrite itself.
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/package.json ./package.json
COPY --from=build /app/src ./src

# (06) Non-root — the official images already ship the `node` user.
USER node

EXPOSE 8080

# (07) Fixed heap cap (192 MB). Node does not read the container limit for
#      this flag: keep it below your --memory value by hand (step 20).
ENV NODE_OPTIONS="--max-old-space-size=192"

# (07) "Running" is not "working". (Kubernetes uses its own probes against
#      the same endpoint.)
HEALTHCHECK --interval=5s --timeout=3s --start-period=20s --retries=3 \
  CMD wget -qO /dev/null http://127.0.0.1:8080/health || exit 1

# (17) Stamp the image with where it came from: git commit, source, build time.
#      Fed by --build-arg (see the `final` make target); defaults keep a bare
#      `docker build` working. Last in the file: a new commit changes only the
#      labels (LABEL makes no layer), so all COPY layers come from the cache.
ARG VCS_REF=unknown
ARG SOURCE_URL=unknown
ARG BUILD_DATE=unknown
LABEL org.opencontainers.image.title="dockerization demo (node)" \
      org.opencontainers.image.revision="$VCS_REF" \
      org.opencontainers.image.source="$SOURCE_URL" \
      org.opencontainers.image.created="$BUILD_DATE"

# (07) Exec form: node is PID 1, receives SIGTERM, shuts down gracefully.
ENTRYPOINT ["node", "src/server.js"]
