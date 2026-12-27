# Two changes vs step 04:
#  1. Runtime base is alpine-based JRE (~half the size of the debian JRE).
#  2. The fat jar is EXPLODED INTO LAYERS: dependencies (changes rarely, big)
#     separate from application classes (changes always, tiny). Docker then
#     pushes/pulls only the layer that actually changed.

FROM maven:3.9-eclipse-temurin-25 AS build

WORKDIR /app

COPY pom.xml .
RUN mvn -q dependency:go-offline

COPY src ./src
RUN mvn -q package -DskipTests

# Split the fat jar into cache-friendly layers (Spring Boot tools jarmode).
RUN java -Djarmode=tools -jar target/app.jar extract --layers --destination extracted

FROM eclipse-temurin:25-jre-alpine

WORKDIR /app

# One COPY per layer, most stable first. A code-only change rebuilds and
# re-uploads ONLY the last one (a few hundred KB, not 20+ MB).
COPY --from=build /app/extracted/dependencies/ ./
COPY --from=build /app/extracted/spring-boot-loader/ ./
COPY --from=build /app/extracted/snapshot-dependencies/ ./
COPY --from=build /app/extracted/application/ ./

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
