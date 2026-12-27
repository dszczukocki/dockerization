# The reference Dockerfile: every technique from the tutorial, applied.
# Each line's comment names the step that earned it a place here.
# Copy this into real projects and adjust; nothing here is decorative.

# (06) Bases pinned by digest — the registry can't change what you build on.
# (08) Build once on the native architecture; bytecode is portable.
FROM --platform=$BUILDPLATFORM maven:3.9-eclipse-temurin-25@sha256:7e461cec477077c1d9e50b13df8aef9018764410f4c4cd7c34803f10c4c99e4c AS build

WORKDIR /app

# (02) A .dockerignore next to the context keeps junk out of COPY.
# (03) Recipe before code — but the cache mount below is what really
#      protects the dependency download.
COPY pom.xml .
COPY src ./src

# (08) Persistent dependency cache, independent of layer invalidation.
RUN --mount=type=cache,target=/root/.m2 mvn -q package -DskipTests

# (05) Explode the fat jar so dependencies and code become separate layers.
RUN java -Djarmode=tools -jar target/app.jar extract --layers --destination extracted

# ---------------------------------------------------------------------------
# (04) Runtime stage: no Maven, no JDK, no sources ship to production.
# (05) Slim JRE base. Alternatives: distroless (smaller surface, no shell)
#      or a jlink runtime (smallest, you own the module list) — step 05.
FROM eclipse-temurin:25-jre-alpine@sha256:28db6fdf60e38945e43d840c0333aeaec66c15943070104f7586fd3c9d1665b0

# (06) Dedicated non-root user.
RUN addgroup -S app && adduser -S app -G app

WORKDIR /app

# (05) Most stable layer first: a code change re-uploads ~300 KB, not 20 MB.
# (06) Files stay root-owned: the app can read itself, not rewrite itself.
COPY --from=build /app/extracted/dependencies/ ./
COPY --from=build /app/extracted/spring-boot-loader/ ./
COPY --from=build /app/extracted/snapshot-dependencies/ ./
COPY --from=build /app/extracted/application/ ./

USER app

EXPOSE 8080

# (07) Heap = 75% of the container memory limit (the JVM default is 25%).
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0"

# (07) "Running" is not "working". (Kubernetes uses its own probes against
#      the same endpoint.)
HEALTHCHECK --interval=5s --timeout=3s --start-period=20s --retries=3 \
  CMD wget -qO /dev/null http://127.0.0.1:8080/actuator/health || exit 1

# (17) Stamp the image with where it came from: git commit, source, build time.
#      Fed by --build-arg (see the `final` make target); defaults keep a bare
#      `docker build` working. Last in the file: a new commit changes only the
#      labels (LABEL makes no layer), so all COPY layers come from the cache.
ARG VCS_REF=unknown
ARG SOURCE_URL=unknown
ARG BUILD_DATE=unknown
LABEL org.opencontainers.image.title="dockerization demo (java)" \
      org.opencontainers.image.revision="$VCS_REF" \
      org.opencontainers.image.source="$SOURCE_URL" \
      org.opencontainers.image.created="$BUILD_DATE"

# (07) Exec form: java is PID 1, receives SIGTERM, shuts down gracefully.
ENTRYPOINT ["java", "-jar", "app.jar"]
