set -eu
cd funny-lexer
java -version
mkdir -p /tmp/main /tmp/tests
find src/main/java -name '*.java' >/tmp/mainfiles
javac -encoding UTF-8 -cp '/usr/share/java/*' -d /tmp/main @/tmp/mainfiles
find src/test/java -name '*.java' >/tmp/testfiles
javac -encoding UTF-8 -cp '/usr/share/java/*:/tmp/main' -d /tmp/tests @/tmp/testfiles
java -Xverify:all -cp '/usr/share/java/*:/tmp/main:/tmp/tests:src/test/resources' org.junit.platform.console.ConsoleLauncher --scan-class-path --details summary

cat >/tmp/probe.funny <<'EOF'
function grow() returns r:int[] { r[0]=42; r[3]=17; }
function pair(a:int) returns x:int,y:int { x=a; y=a+1; }
function use_pair(a:int) returns r:int uses x,y { x,y=pair(a); r=x+y; }
function check_assert(a:int) returns r:int { assert a>0; r=a; }
function check_assume(a:int) returns r:int { assume a>0; r=a; }
function divide(a:int,b:int) returns r:int { r=a/b; }
function wrap() returns r:int { r=2147483647+1; }
EOF
run() { java -Xverify:all -cp '/usr/share/java/*:/tmp/main' funny.CompileMain /tmp/probe.funny --class-name Probe --out /tmp/out "$@"; }
run --run grow | tee /tmp/grow
grep -Fx '[42, 0, 0, 17]' /tmp/grow
run --run use_pair --arg 8 | tee /tmp/pair
grep -Fx 17 /tmp/pair
run --run wrap | tee /tmp/wrap
grep -Fx -- -2147483648 /tmp/wrap
for n in check_assert check_assume; do
  run --run "$n" --arg 0 | tee /tmp/uncheck
  grep -Fx 0 /tmp/uncheck
  if run --runtime-asserts --run "$n" --arg 0 > /tmp/checked 2>&1; then echo 'FAIL expected assertion'; exit 1; fi
  cat /tmp/checked
  grep 'AssertionError' /tmp/checked
  run --runtime-asserts --run "$n" --arg 1 | tee /tmp/checkedok
  grep -Fx 1 /tmp/checkedok
done
if run --run divide --arg 1 --arg 0 > /tmp/div 2>&1; then exit 1; fi
cat /tmp/div
grep 'ArithmeticException' /tmp/div
echo 'Independent JVM and runtime-asserts checks passed'

cat >/tmp/logic.funny <<'EOF'
function logical(a:int) returns r:int { assert a + 1 > a; r=a; }
EOF
echo 'Logical integer boundary: mathematical predicate a+1>a at MAX_INT'
set +e
java -Xverify:all -cp '/usr/share/java/*:/tmp/main' funny.CompileMain /tmp/logic.funny --class-name Logic --out /tmp/out --runtime-asserts --run logical --arg 2147483647
echo "logic exit=$?"
set -e
