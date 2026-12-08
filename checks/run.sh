set -eu
go version
export GOPROXY=off GOSUMDB=off GOTOOLCHAIN=local GOCACHE=/tmp/gocache GOMODCACHE=/tmp/gomodcache
cp -R /opt/gomodcache "$GOMODCACHE"
chmod -R u+w "$GOMODCACHE"
go test ./...
