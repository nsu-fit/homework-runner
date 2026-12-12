set -eu
java -version
mkdir -p target/project-check
javac -encoding UTF-8 -cp lib/funny-runtime.jar -d target/project-check $(find src/main/java -name '*.java') $(find src/test/java -name '*Regression.java')
cp=target/project-check:lib/funny-runtime.jar
for c in ProjectRegression FinalRegression HW6Regression; do java -Xverify:all -cp "$cp" "org.example.$c"; done
cat >/tmp/independent.funny <<'EOF'
grow() returns a:int[] { a[0]=42; a[3]=17; }
pair(x:int) returns a:int,b:int { a=x+1; b=x-1; }
swapped(x:int) returns a:int,b:int { b,a=pair(x); }
localcopy(x:int[]) returns a:int[] { a=x; a[3]=42; }
EOF
run() { java -Xverify:all -cp "$cp" org.example.FunnyCompiler run /tmp/independent.funny Independent target/demo "$@"; }
test "$(run grow)" = '[42, 0, 0, 17]'
test "$(run swapped 7)" = '[6, 8]'
test "$(run localcopy '[1,2]')" = '[1, 2, 0, 42]'
echo "Independent ABI and growth checks: 3 passed"
