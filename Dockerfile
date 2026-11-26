# --- Giai đoạn 1: Build React/Vite Frontend ---
FROM node:20-alpine AS frontend-builder
WORKDIR /app/frontend
COPY microshop-frontend/package.json ./
RUN npm install
COPY microshop-frontend/ ./
RUN npm run build

# --- Giai đoạn 2: Build Backend API Gateway (Java 25) ---
FROM eclipse-temurin:25-jdk AS backend-builder
WORKDIR /app/backend
COPY microshop/mvnw ./
COPY microshop/.mvn ./.mvn
COPY microshop/pom.xml ./
COPY microshop/common-events ./common-events
COPY microshop/api-gateway ./api-gateway
COPY microshop/auth-service/pom.xml ./auth-service/pom.xml
COPY microshop/product-service/pom.xml ./product-service/pom.xml
COPY microshop/order-service/pom.xml ./order-service/pom.xml
COPY microshop/payment-service/pom.xml ./payment-service/pom.xml
COPY microshop/notification-service/pom.xml ./notification-service/pom.xml

# Xóa UI tĩnh cũ và nhúng bản build React (dist) vào static của api-gateway
RUN rm -rf api-gateway/src/main/resources/static/*
COPY --from=frontend-builder /app/frontend/dist ./api-gateway/src/main/resources/static

RUN chmod +x mvnw && ./mvnw -pl api-gateway package -DskipTests

# --- Giai đoạn 3: Runtime Image nhẹ để chạy thật ---
FROM eclipse-temurin:25-jre
WORKDIR /app
COPY microshop/docker/healthcheck.sh /usr/local/bin/healthcheck
RUN chmod +x /usr/local/bin/healthcheck
COPY --from=backend-builder /app/backend/api-gateway/target/app.jar app.jar

ENV JAVA_OPTS="-XX:MaxRAMPercentage=75 -XX:+UseSerialGC -XX:TieredStopAtLevel=1"
EXPOSE 8080
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar app.jar"]