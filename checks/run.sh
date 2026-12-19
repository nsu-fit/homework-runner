set -eu
export GOCACHE=/tmp/gocache GOPATH=/tmp/go GOTOOLCHAIN=local
sh runtime/build.sh
go build -buildvcs=false -o /tmp/funnyc ./cmd/compiler
cat > /tmp/independent.funny <<'EOF'
triple(x: int) returns a: int, b: int, c: int {
  a = x;
  b = x + 1;
  c = x + 2;
}
main() returns r: int uses a: int, b: int, c: int, t: int[], u: int[] {
  a,b,c = triple(5);
  t[3] = 9;
  u = t;
  u[0] = 7;
  r = a + b + c + t[0] + u[0] + length(t);
}
boom(x: int) returns r: int uses d: int {
  d = 10 / x;
  r = 1;
}
guard(x: int) returns r: int {
  assert (x > 0);
  r = 1;
}
EOF

run() { printf '\nCASE %s\n' "$*"; set +e; /tmp/funnyc run /tmp/independent.funny "$@"; rc=$?; set -e; echo "rc=$rc"; }
run --entry main
run --entry main --opt=false
run --entry boom --args 0
run --entry boom --args 0 --opt=false
run --entry guard --args 0
run --entry guard --args 0 --runtime-asserts
