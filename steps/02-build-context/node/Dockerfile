# Identical to step 01 on purpose. The fix in this step is not in the
# Dockerfile — it's the .dockerignore file next to the build context.
FROM node:24

WORKDIR /app

COPY . .

RUN npm install

EXPOSE 8080

CMD node src/server.js
