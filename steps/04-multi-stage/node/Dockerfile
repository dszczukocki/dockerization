# Two stages: a fat build environment and a lean runtime image.
# Only what's COPY --from'd out of the build stage ships to production.

# ---- build stage: full toolchain (compilers for native addons), thrown away ----
FROM node:24 AS build

WORKDIR /app

COPY package*.json ./
# Production dependencies only: dev tooling (linters, test frameworks)
# never ships. Our app has none — real ones always do.
RUN npm ci --omit=dev

COPY src ./src

# ---- runtime stage: needs only node, node_modules and the sources ----
FROM node:24-slim

ENV NODE_ENV=production

WORKDIR /app

COPY --from=build /app ./

EXPOSE 8080

# Exec form from here on: node is PID 1 and receives signals directly.
ENTRYPOINT ["node", "src/server.js"]
