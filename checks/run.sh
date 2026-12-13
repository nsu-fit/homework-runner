#!/bin/bash
set -eu
export GOTOOLCHAIN=local
go version; java -version; z3 -version; clang --version
go test -v ./...
