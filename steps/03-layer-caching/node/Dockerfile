# One change from step 02: dependencies are resolved BEFORE the source code
# is copied. Docker's layer cache reuses a layer as long as its inputs are
# unchanged — and package.json changes rarely, while src/ changes constantly.
FROM node:24

WORKDIR /app

# Layer 1: only the build recipe. Invalidated only when the manifest changes.
COPY package*.json ./

# Layer 2: install all dependencies from the lockfile. Cached until
# package.json / package-lock.json change. (npm ci, not npm install:
# reproducible, and fails loudly if the lockfile is out of date.)
RUN npm ci

# Layer 3: the code. Changes daily — but everything above stays cached.
COPY src ./src

EXPOSE 8080

CMD ["node", "src/server.js"]
