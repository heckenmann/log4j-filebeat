FROM maven:3.9.9-eclipse-temurin-11 AS build
WORKDIR /build
COPY pom.xml ./
COPY src/ src/
RUN mvn --batch-mode --no-transfer-progress clean verify

FROM eclipse-temurin:11-jre
WORKDIR /opt/logger
COPY --from=build /build/target/libs/ libs/
COPY --from=build /build/target/logger.jar ./
COPY log4j2.properties ./
CMD ["java", "-Dlog4j.configurationFile=file:/opt/logger/log4j2.properties", "-jar", "logger.jar"]
