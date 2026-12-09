set -u
go version; java -version
export GOPROXY=off GOSUMDB=off GOTOOLCHAIN=local GOCACHE=/tmp/gocache GOMODCACHE=/tmp/gomodcache
rc=0
go test ./... || rc=1
go build -buildvcs=false -o /tmp/funnyc ./cmd/funnyc || exit 1
export JAVA_TOOL_OPTIONS=-Xverify:all
/tmp/funnyc run examples/t1/arith.fun sum_to 100 || rc=1
/tmp/funnyc run examples/t1/arith.fun divmod 17 5 || rc=1
exit "$rc"
