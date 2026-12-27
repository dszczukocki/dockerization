# One change from step 02: dependencies are resolved BEFORE the source code
# is copied. Docker's layer cache reuses a layer as long as its inputs are
# unchanged — and pom.xml changes rarely, while src/ changes constantly.
FROM maven:3.9-eclipse-temurin-25

WORKDIR /app

# Layer 1: only the build recipe. Invalidated only when pom.xml changes.
COPY pom.xml .

# Layer 2: download all dependencies. Cached until pom.xml changes.
RUN mvn -q dependency:go-offline

# Layer 3: the code. Changes daily — but everything above stays cached.
COPY src ./src

RUN mvn -q package -DskipTests

EXPOSE 8080

CMD ["java", "-jar", "target/app.jar"]
