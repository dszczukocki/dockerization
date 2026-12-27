# Identical to step 01 on purpose. The fix in this step is not in the
# Dockerfile — it's the .dockerignore file next to the build context.
FROM maven:3.9-eclipse-temurin-25

WORKDIR /app

COPY . .

RUN mvn -q package -DskipTests

EXPOSE 8080

CMD java -jar target/app.jar
