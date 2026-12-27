# Three changes vs step 05:
#  1. Base images pinned BY DIGEST — a tag can be repointed (or hijacked),
#     a digest cannot. You now decide when the base changes, not the registry.
#  2. A non-root user runs the app. The official node images already ship
#     one (`node`, uid 1000) — you only have to switch to it.
#  3. App files stay owned by root and read-only to that user — the process
#     cannot modify its own code. (Deliberately NOT --chown=node: the app
#     needs to read its files, not own them.)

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

ENTRYPOINT ["node", "src/server.js"]
