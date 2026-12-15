# FROM maven:3.10.2-eclipse-temurin-21 AS builder
# WORKDIR /app
# COPY . .
# RUN mvn clean package

# FROM tomcat:10.1-jre21-temurin
# COPY --from=builder /app/target/*.war webapps/student.war
# EXPOSE 8080
# CMD ["catalina.sh","run"]

FROM tomcat:10.1-jdk21
COPY target/student-management-v2.war /usr/local/tomcat/webapps/student.war
EXPOSE 8080
CMD ["catalina.sh", "run"]
