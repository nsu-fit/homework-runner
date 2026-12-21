FROM eclipse-temurin:26-jdk
RUN apt-get update && apt-get install -y --no-install-recommends maven && rm -rf /var/lib/apt/lists/*
COPY deps.xml /tmp/deps.xml
RUN mvn -B -f /tmp/deps.xml dependency:copy-dependencies -DoutputDirectory=/opt/deps
