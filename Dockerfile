FROM maven:3.9.9-eclipse-temurin-17 AS build

WORKDIR /workspace

COPY pom.xml .
RUN mvn -B dependency:go-offline

COPY src ./src
RUN mvn -B package -DskipTests

FROM eclipse-temurin:17-jre

WORKDIR /app

RUN groupadd --system app && useradd --system --gid app app

COPY --from=build /workspace/target/*.jar app.jar

# Application Insights Java agent — baked in but NOT activated here on purpose.
# Activation is a runtime toggle: Terraform sets
# JAVA_TOOL_OPTIONS=-javaagent:/app/applicationinsights-agent.jar per env
# (enable_app_insights_agent), so one image serves all envs and telemetry can be
# flipped on/off without a rebuild. The agent reads APPLICATIONINSIGHTS_CONNECTION_STRING
# (injected by TF) for its destination. Placed before chown so the non-root app
# user can read it.
ADD https://github.com/microsoft/ApplicationInsights-Java/releases/download/3.7.11/applicationinsights-agent-3.7.11.jar /app/applicationinsights-agent.jar

RUN chown -R app:app /app

USER app

ENV APP_DB_HOST=postgres \
    APP_DB_PORT=5432 \
    APP_DB_NAME=ismd \
    APP_DB_USER=ismd \
    APP_DB_PASSWORD=ismd \
    APP_LLM_ENABLED=false \
    APP_LLM_PROVIDER=OPENAI \
    APP_LLM_MODEL=gpt-4o-mini \
    APP_LLM_API_KEY="" \
    APP_LLM_ENDPOINT_URL="" \
    APP_LLM_MAX_TOKENS=1024 \
    APP_LLM_TEMPERATURE=0.2 \
    APP_LLM_TIMEOUT=60s

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
