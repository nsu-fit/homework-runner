FROM golang:1.27.1-bookworm
RUN mkdir -p /tmp/deps /opt/gomodcache && cd /tmp/deps && go mod init trusted.example/deps && GOMODCACHE=/opt/gomodcache go mod download github.com/spf13/cobra@v1.10.2 github.com/spf13/pflag@v1.0.9 github.com/inconshreveable/mousetrap@v1.1.0 && chmod -R a+rX /opt/gomodcache
