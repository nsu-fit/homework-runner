set -eu
export GOCACHE=/tmp/gocache GOPROXY=off GOSUMDB=off
go version
go test ./...
go run ./examples/hw6/checker
cd examples/hw5
spin -a protocol.pml
gcc -O2 -o pan pan.c
for p in p1 p2 p3 p4 p5; do echo "$p"; ./pan -a -N "$p" | grep -E 'errors:|states, stored'; done
