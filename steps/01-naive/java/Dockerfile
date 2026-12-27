# The Dockerfile most people write first. It works — and that's the only
# good thing about it. Every later step fixes one of its problems.
FROM maven:3.9-eclipse-temurin-25

WORKDIR /app

# Copies EVERYTHING in the build context: sources, junk, IDE files.
# Any change to any file invalidates this layer and everything after it.
COPY . .

# Downloads all dependencies and compiles — inside the final image, every time.
RUN mvn -q package -DskipTests

EXPOSE 8080

# Shell form: the actual process is /bin/sh, java is its child.
# SIGTERM goes to the shell and dies there — see step 07.
CMD java -jar target/app.jar
