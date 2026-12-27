# Two changes vs step 06, both about how the container BEHAVES in a fleet:
#  1. HEALTHCHECK — the orchestrator learns "running" is not "working".
#  2. Container-sized heap — the JVM reads the container limit by itself, but
#     by default uses only 25% of it for the heap. MaxRAMPercentage=75 lets
#     the app use most of the memory you give it.
# (The exec-form ENTRYPOINT has been here since step 04 — this step's README
#  finally shows what it buys you: graceful shutdown on SIGTERM.)

FROM maven:3.9-eclipse-temurin-25@sha256:7e461cec477077c1d9e50b13df8aef9018764410f4c4cd7c34803f10c4c99e4c AS build

WORKDIR /app

COPY pom.xml .
RUN mvn -q dependency:go-offline

COPY src ./src
RUN mvn -q package -DskipTests

RUN java -Djarmode=tools -jar target/app.jar extract --layers --destination extracted

FROM eclipse-temurin:25-jre-alpine@sha256:28db6fdf60e38945e43d840c0333aeaec66c15943070104f7586fd3c9d1665b0

RUN addgroup -S app && adduser -S app -G app

WORKDIR /app

COPY --from=build /app/extracted/dependencies/ ./
COPY --from=build /app/extracted/spring-boot-loader/ ./
COPY --from=build /app/extracted/snapshot-dependencies/ ./
COPY --from=build /app/extracted/application/ ./

USER app

EXPOSE 8080

# Heap = 75% of the container memory LIMIT (the JVM default is only 25%).
ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0"

# Note: docker/compose honor this; Kubernetes ignores it (uses its own probes).
HEALTHCHECK --interval=5s --timeout=3s --start-period=20s --retries=3 \
  CMD wget -qO /dev/null http://127.0.0.1:8080/actuator/health || exit 1

ENTRYPOINT ["java", "-jar", "app.jar"]
