FROM golang:1.27.1-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends openjdk-17-jdk-headless z3 && rm -rf /var/lib/apt/lists/*
ENV GOMODCACHE=/opt/gomodcache
RUN go mod download github.com/spf13/cobra@v1.10.2 github.com/spf13/pflag@v1.0.9 github.com/inconshreveable/mousetrap@v1.1.0
