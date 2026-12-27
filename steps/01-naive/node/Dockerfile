# The Dockerfile most people write first. It works — and that's the only
# good thing about it. Every later step fixes one of its problems.
FROM node:24

WORKDIR /app

# Copies EVERYTHING in the build context: sources, junk, IDE files —
# and node_modules if someone installed on the host.
# Any change to any file invalidates this layer and everything after it.
COPY . .

# Downloads all dependencies — inside the final image, every time.
RUN npm install

EXPOSE 8080

# Shell form: the actual process is /bin/sh, node is its child.
# SIGTERM goes to the shell and dies there — see step 07.
CMD node src/server.js
