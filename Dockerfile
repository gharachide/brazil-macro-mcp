# syntax=docker/dockerfile:1

# Build: same Maven as the wrapper (3.10.2) on JDK 25 LTS, the JDK the image runs; dependencies cached.
# Dependabot ignores this image (see .github/dependabot.yml): bump it by hand with the wrapper.
FROM maven:3.10.2-eclipse-temurin-25 AS build
WORKDIR /workspace
COPY pom.xml .
COPY src ./src
RUN --mount=type=cache,target=/root/.m2 mvn -B -ntp -DskipTests package

# Run: JRE only, unprivileged user.
FROM eclipse-temurin:25-jre
LABEL org.opencontainers.image.title="brazil-macro-mcp" \
      org.opencontainers.image.description="MCP server for cited, fail-closed Banco Central do Brasil data" \
      org.opencontainers.image.source="https://github.com/gharachide/brazil-macro-mcp" \
      org.opencontainers.image.licenses="MIT"
RUN groupadd --gid 10001 mcp \
    && useradd --uid 10001 --gid mcp --create-home --shell /usr/sbin/nologin mcp
WORKDIR /app
COPY --from=build /workspace/target/brazil-macro-mcp.jar /app/brazil-macro-mcp.jar
USER 10001
# Listen on all interfaces inside the container; publish the port explicitly with -p.
ENV SERVER_ADDRESS=0.0.0.0
EXPOSE 8080
# The audit log lives in /home/mcp/.brazil-macro-mcp; mount a volume there to keep it.
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "/app/brazil-macro-mcp.jar"]
