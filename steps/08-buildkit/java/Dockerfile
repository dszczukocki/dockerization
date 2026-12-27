# Two BuildKit features vs step 07:
#  1. --mount=type=cache on ~/.m2: a persistent cache that lives OUTSIDE the
#     layer model. Even when the layer is invalidated (pom.xml changed), the
#     already-downloaded jars are still there — only deltas are fetched.
#     This replaces the go-offline/two-COPY dance from step 03.
#  2. --platform=$BUILDPLATFORM on the build stage: bytecode is arch-independent,
#     so in a multi-arch build we compile ONCE natively instead of once per
#     target architecture under slow emulation.

FROM --platform=$BUILDPLATFORM maven:3.9-eclipse-temurin-25@sha256:7e461cec477077c1d9e50b13df8aef9018764410f4c4cd7c34803f10c4c99e4c AS build

WORKDIR /app

COPY pom.xml .
COPY src ./src

RUN --mount=type=cache,target=/root/.m2 mvn -q package -DskipTests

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

ENV JAVA_TOOL_OPTIONS="-XX:MaxRAMPercentage=75.0"

HEALTHCHECK --interval=5s --timeout=3s --start-period=20s --retries=3 \
  CMD wget -qO /dev/null http://127.0.0.1:8080/actuator/health || exit 1

ENTRYPOINT ["java", "-jar", "app.jar"]
