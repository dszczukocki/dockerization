# (19) The image is your gate: tests run *inside the build*. If a test is red,
# no image comes out — you cannot ship, package, or push a broken artifact.
# Carries every earlier fix (see final/); the only new idea is the `test` stage.

FROM maven:3.9-eclipse-temurin-25@sha256:7e461cec477077c1d9e50b13df8aef9018764410f4c4cd7c34803f10c4c99e4c AS base
WORKDIR /app
COPY pom.xml .
RUN --mount=type=cache,target=/root/.m2 mvn -q dependency:go-offline
COPY src ./src

# ---- test stage: the fast gate. `docker build --target test` stops here,
#      runs only the unit tests, and exits non-zero the moment one fails.
FROM base AS test
RUN --mount=type=cache,target=/root/.m2 mvn -q test

# ---- build stage: `mvn package` runs the tests again, so the runtime image
#      below literally cannot be produced from a red test suite.
FROM base AS build
RUN --mount=type=cache,target=/root/.m2 mvn -q package
RUN java -Djarmode=tools -jar target/app.jar extract --layers --destination extracted

# ---- runtime stage: unchanged from final/ — lean, non-root, layered jar.
FROM eclipse-temurin:25-jre-alpine@sha256:28db6fdf60e38945e43d840c0333aeaec66c15943070104f7586fd3c9d1665b0
RUN addgroup -S app && adduser -S app -G app
WORKDIR /app
COPY --from=build /app/extracted/dependencies/ ./
COPY --from=build /app/extracted/spring-boot-loader/ ./
COPY --from=build /app/extracted/snapshot-dependencies/ ./
COPY --from=build /app/extracted/application/ ./
USER app
EXPOSE 8080
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0"
HEALTHCHECK --interval=5s --timeout=3s --start-period=20s --retries=3 \
  CMD wget -qO /dev/null http://127.0.0.1:8080/actuator/health || exit 1
ENTRYPOINT ["java", "-jar", "app.jar"]
