# Two stages: a fat build environment and a lean runtime image.
# Only what's COPY --from'd out of the build stage ships to production.

# ---- build stage: needs Maven + JDK, will be thrown away ----
FROM maven:3.9-eclipse-temurin-25 AS build

WORKDIR /app

COPY pom.xml .
RUN mvn -q dependency:go-offline

COPY src ./src
RUN mvn -q package -DskipTests

# ---- runtime stage: needs only a JRE and the jar ----
FROM eclipse-temurin:25-jre

WORKDIR /app

COPY --from=build /app/target/app.jar app.jar

EXPOSE 8080

# Exec form from here on: java is PID 1 and receives signals directly.
ENTRYPOINT ["java", "-jar", "app.jar"]
