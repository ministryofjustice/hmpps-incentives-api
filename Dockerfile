ARG BASE_IMAGE=ghcr.io/ministryofjustice/hmpps-distroless-java:25-jre
FROM --platform=$BUILDPLATFORM ${BASE_IMAGE} AS builder

ARG BUILD_NUMBER
ENV BUILD_NUMBER=${BUILD_NUMBER:-1_0_0}

USER 0:0
WORKDIR /builder
COPY hmpps-incentives-api-${BUILD_NUMBER}.jar app.jar
RUN ["java", "-Djarmode=tools", "-jar", "app.jar", "extract", "--layers", "--destination", "extracted"]

FROM ${BASE_IMAGE}

USER 2000:2000

ARG BUILD_NUMBER
ENV BUILD_NUMBER=${BUILD_NUMBER:-1_0_0}

WORKDIR /app
# PostgreSQL JDBC uses the home directory to locate the RDS CA bundle.
ENV HOME=/home/appuser
COPY --chown=2000:2000 applicationinsights.json ./
COPY --chown=2000:2000 applicationinsights.dev.json ./
COPY --chown=2000:2000 applicationinsights-agent*.jar ./agent.jar
COPY --from=builder --chown=2000:2000 /builder/extracted/dependencies/ ./
COPY --from=builder --chown=2000:2000 /builder/extracted/spring-boot-loader/ ./
COPY --from=builder --chown=2000:2000 /builder/extracted/snapshot-dependencies/ ./
COPY --from=builder --chown=2000:2000 /builder/extracted/application/ ./

ENTRYPOINT ["java", "-Duser.home=/home/appuser", "-XX:+ExitOnOutOfMemoryError", "-XX:+AlwaysActAsServerClassMachine", "-javaagent:agent.jar", "-jar", "app.jar"]
