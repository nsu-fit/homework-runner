set -eu
cd project
bash scripts/build.sh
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

cat >/tmp/boom.funny <<'EOF'
boom(x: int) returns r: int uses d: int {
  d = 10 / x;
  r = 1;
}
EOF
cat >/tmp/guard.funny <<'EOF'
guard(x: int) returns r: int {
  assert (x > 0);
  r = 1;
}
EOF
cat >/tmp/triple.funny <<'EOF'
triple(x: int) returns a: int, b: int, c: int {
  a = x;
  b = x + 1;
  c = x + 2;
}
main() returns r: int uses a: int, b: int, c: int {
  a,b,c = triple(5);
  r = a+b+c;
}
EOF
run() { printf '\nCASE %s\n' "$*"; set +e; java -jar libs/funnyc.jar "$@"; rc=$?; set -e; echo "rc=$rc"; }
run /tmp/triple.funny --run main
run --tuple=pojo /tmp/triple.funny --run main
run /tmp/boom.funny --run boom 0
run --no-opt /tmp/boom.funny --run boom 0
run /tmp/guard.funny --run guard 0
run --runtime-asserts /tmp/guard.funny --run guard 0
