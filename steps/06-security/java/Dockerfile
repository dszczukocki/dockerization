# Three changes vs step 05:
#  1. Base images pinned BY DIGEST — a tag can be repointed (or hijacked),
#     a digest cannot. You now decide when the base changes, not the registry.
#  2. A dedicated non-root user runs the app.
#  3. App files stay owned by root and read-only to that user — the process
#     cannot modify its own code. (Deliberately NOT --chown=app: the app
#     needs to read its files, not own them.)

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

ENTRYPOINT ["java", "-jar", "app.jar"]
