# Two BuildKit features vs step 07:
#  1. --mount=type=cache on ~/.npm: a persistent cache that lives OUTSIDE the
#     layer model. Even when the layer is invalidated (package.json changed),
#     the already-downloaded tarballs are still there — only deltas are
#     fetched. This backstops the manifest-first COPY from step 03.
#  2. --platform=$BUILDPLATFORM on the build stage: pure-JS dependencies are
#     arch-independent, so in a multi-arch build we install ONCE natively
#     instead of once per target architecture under slow emulation.
#     (Careful: with native addons in the tree, the install IS arch-specific
#     and this shortcut no longer applies.)

FROM --platform=$BUILDPLATFORM node:24@sha256:392e1e23f34da768d8d1f4e502b64f200d3be3465934d4b7930f57d7e2fc1989 AS build

WORKDIR /app

COPY package*.json ./

RUN --mount=type=cache,target=/root/.npm npm ci --omit=dev

COPY src ./src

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
