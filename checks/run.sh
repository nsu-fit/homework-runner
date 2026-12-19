set -eu
export GOCACHE=/tmp/gocache GOPATH=/tmp/go GOTOOLCHAIN=local
java -version; go version
sh runtime/build.sh
go test ./...
go run ./cmd/compiler run examples/step07/growarray.funny --entry grow
sh examples/tv/run.sh
