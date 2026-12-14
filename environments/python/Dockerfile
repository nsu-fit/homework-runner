FROM ubuntu:24.04
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends python3 python3-pytest default-jdk-headless ca-certificates && rm -rf /var/lib/apt/lists/*
ENV LC_ALL=C.UTF-8
