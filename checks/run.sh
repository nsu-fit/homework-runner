set -eu
java -version
mkdir -p target/project-check
javac -encoding UTF-8 -cp lib/funny-runtime.jar -d target/project-check $(find src/main/java -name '*.java') $(find src/test/java -name '*Regression.java')
cp=target/project-check:lib/funny-runtime.jar
for c in ProjectRegression FinalRegression HW6Regression; do java -Xverify:all -cp "$cp" "org.example.$c"; done
cat >/tmp/independent.funny <<'EOF'
function grow() returns a:int[] { a[0]=42; a[3]=17; }
function pair(x:int) returns a:int,b:int { a=x+1; b=x-1; }
function swap(x:int) returns a:int,b:int { b,a=pair(x); }
EOF
for spec in 'grow' 'swap 7'; do java -Xverify:all -cp "$cp" org.example.FunnyCompiler run /tmp/independent.funny Independent target/demo $spec; done
