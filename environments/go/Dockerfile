FROM golang:1.27.1-bookworm
RUN apt-get update && apt-get install -y --no-install-recommends spin gcc && rm -rf /var/lib/apt/lists/*
RUN mkdir /tmp/deps && cd /tmp/deps && go mod init deps && go get github.com/spf13/cobra@v1.10.2 && chmod -R a+rX /go/pkg/mod
