set -eu
java -version
mkdir -p target/project-check
javac -encoding UTF-8 -cp lib/funny-runtime.jar -d target/project-check $(find src/main/java -name '*.java') $(find src/test/java -name '*Regression.java')
cp=target/project-check:lib/funny-runtime.jar
for c in ProjectRegression FinalRegression HW6Regression; do java -Xverify:all -cp "$cp" "org.example.$c"; done
java -Xverify:all -cp "$cp" org.example.BonusRegression examples
cat >/tmp/independent.funny <<'EOF'
pair(x:int) returns a:int,b:int,c:int { a=x+1; b=x-1; c=x*2; }
swapped(x:int) returns a:int,b:int,c:int { c,b,a=pair(x); }
f(x:int) returns r:int { r=x+1; assert r>0; assume r<10; }
EOF
run() { java -Xverify:all -cp "$cp" org.example.FunnyCompiler run "$@"; }
test "$(run /tmp/independent.funny Independent target/demo swapped 7)" = '[14, 6, 8]'
test "$(run --record-results /tmp/independent.funny Independent target/demo swapped 7)" = '[14, 6, 8]'
test "$(run /tmp/independent.funny Independent target/demo f -2)" = '-1'
test "$(run --runtime-asserts /tmp/independent.funny Independent target/demo f 3)" = '4'
if run --runtime-asserts /tmp/independent.funny Independent target/demo f -2 >/tmp/result 2>&1; then echo FAIL_ASSERT; exit 1; fi
grep AssertionError /tmp/result
if run --runtime-asserts /tmp/independent.funny Independent target/demo f 20 >/tmp/result 2>&1; then echo FAIL_ASSUME; exit 1; fi
grep AssertionError /tmp/result
echo INDEPENDENT_BONUS_PASS