# (19) The image is your gate: tests run *inside the build*. If a test is red,
# no image comes out. Carries every earlier fix (see final/); the new idea is
# the `test` stage, run with node's built-in runner — no dev dependency to add.

FROM node:24@sha256:392e1e23f34da768d8d1f4e502b64f200d3be3465934d4b7930f57d7e2fc1989 AS base
WORKDIR /app
COPY package*.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev
COPY src ./src
COPY test ./test

# ---- test stage: the gate. `docker build --target test` runs only the tests
#      and exits non-zero on the first failure.
FROM base AS test
RUN node --test

# ---- build stage: same tests gate the runtime image below.
FROM base AS build
RUN node --test

# ---- runtime stage: unchanged from final/ — lean, non-root. Tests never ship.
FROM node:24-alpine@sha256:a0b9bf06e4e6193cf7a0f58816cc935ff8c2a908f81e6f1a95432d679c54fbfd
ENV NODE_ENV=production
WORKDIR /app
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/package.json ./package.json
COPY --from=build /app/src ./src
USER node
EXPOSE 8080
ENV NODE_OPTIONS="--max-old-space-size=192"
HEALTHCHECK --interval=5s --timeout=3s --start-period=20s --retries=3 \
  CMD wget -qO /dev/null http://127.0.0.1:8080/health || exit 1
ENTRYPOINT ["node", "src/server.js"]
