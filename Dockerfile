FROM eclipse-temurin:17-jre

WORKDIR /app

COPY target/shopcalc.jar shopcalc.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "shopcalc.jar"]
