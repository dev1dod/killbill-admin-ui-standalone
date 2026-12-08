# syntax=docker/dockerfile:1

# ---- Stage 1: build the WAR with JRuby + Warbler ----
FROM jruby:10.0.8.0-jdk21 AS build

ENV JRUBY_OPTS="-J-Xmx1024M"

RUN apt-get update \
 && apt-get install -y --no-install-recommends git \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . .

# Normalize line endings (Windows checkouts use CRLF) and build the war
RUN find bin build.sh -type f -exec sed -i 's/\r$//' {} + \
 && chmod +x bin/* build.sh \
 && bash ./build.sh

# ---- Stage 2: run it on Tomcat 10 / JDK 21 ----
FROM tomcat:10.1-jdk21-temurin

RUN rm -rf /usr/local/tomcat/webapps/*
COPY --from=build /src/killbill-admin-ui-standalone.war /usr/local/tomcat/webapps/ROOT.war

# Runtime configuration (override with -e at `docker run`):
#   KILLBILL_URL          Kill Bill server URL
#   KAUI_DB_ADAPTER       mysql2 (default), postgresql, sqlite3
#   KAUI_DB_URL           JDBC URL of the Kaui database
#   KAUI_DB_USERNAME / KAUI_DB_PASSWORD
ENV KILLBILL_URL=http://killbill:8080 \
    KAUI_DB_ADAPTER=mysql2 \
    KAUI_DB_URL="jdbc:mysql://db:3306/kaui?useUnicode=true&useJDBCCompliantTimezoneShift=true&useLegacyDatetimeCode=false&serverTimezone=UTC&allowPublicKeyRetrieval=true" \
    KAUI_DB_USERNAME=root \
    KAUI_DB_PASSWORD=root \
    RAILS_ENV=production

EXPOSE 8080
CMD ["catalina.sh", "run"]
