# Two changes vs step 04:
#  1. Runtime base is node:24-alpine (a fraction of the debian-slim size).
#  2. The app ships as CACHE-FRIENDLY LAYERS: node_modules (changes rarely,
#     big) separate from src/ (changes always, tiny). Docker then
#     pushes/pulls only the layer that actually changed.
#     (Java needs a jar-explode step for this — in node it's one COPY per
#     directory, most stable first.)

FROM node:24 AS build

WORKDIR /app

COPY package*.json ./
RUN npm ci --omit=dev

COPY src ./src

FROM node:24-alpine

ENV NODE_ENV=production

WORKDIR /app

# One COPY per layer, most stable first. A code-only change rebuilds and
# re-uploads ONLY the last one (a few KB, not the whole dependency tree).
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/package.json ./package.json
COPY --from=build /app/src ./src

EXPOSE 8080

ENTRYPOINT ["node", "src/server.js"]
