set -eu
cd hw3-hw4-fin
java -version
mkdir -p target/generated-sources target/classes target/test-classes
cup -destdir target/generated-sources -parser parser src/main/cup/parser.cup
jflex -d target/generated-sources src/main/flex/funny.flex
CP=$(find /usr/share/java -name '*.jar' | paste -sd:)
JAR=/tmp/funny-runtime.jar
base64 -d /checks/runtime.b64 > "$JAR"
sha256sum "$JAR"
CP=$CP:$JAR
javac -encoding UTF-8 -cp "$CP" -d target/classes $(find src/main/java target/generated-sources -name '*.java')
javac -encoding UTF-8 -cp "$CP:target/classes" -d target/test-classes $(find src/test/java -name '*.java')
java -cp "$CP:target/classes:target/test-classes:src/test/resources" org.junit.platform.console.ConsoleLauncher --scan-class-path || echo AUTHOR_TEST_FAILED

run() {
  file=$1
  label=$2
  java -Xverify:all -cp "$CP:target/classes" tvdsl.fin.Main run "$file" main "/tmp/$label" >"/tmp/$label.log" 2>&1
  rc=$?
  echo "$label exit=$rc"
  tail -n 10 "/tmp/$label.log"
}
cat >/tmp/tuple.funny <<'EOF'
triple(a:int) returns x:int,y:int,z:int {x=a;y=a+1;z=a+2;}
main() returns r:int uses a:int,b:int,c:int {a,b,c=triple(3);r=a*100+b*10+c;}
EOF
cat >/tmp/conflict.funny <<'EOF'
main() returns r:int uses t0:int { t0=7; r=1+2; r=r+t0; }
EOF
cat >/tmp/arith.funny <<'EOF'
main() returns r:int {r=2147483647+1;}
EOF
cat >/tmp/array.funny <<'EOF'
main() returns r:int uses a:int[],b:int[] {a[0]=42;b=a;b[3]=17;r=length(a)*100+length(b)*10+b[3]+b[1];}
EOF
cat >/tmp/divzero.funny <<'EOF'
main() returns r:int uses a:int {a=0;r=1/a;}
EOF
cat >/tmp/badindex.funny <<'EOF'
main() returns r:int uses a:int[] {r=a[0];}
EOF
cat >/tmp/negative.funny <<'EOF'
f(a:int) returns r:int {a=1;r=a;}
main() returns r:int {r=f(2);}
EOF
set +e
run /tmp/tuple.funny tuple
run /tmp/conflict.funny collision
run /tmp/arith.funny overflow
run /tmp/array.funny array
run /tmp/divzero.funny divzero
run /tmp/badindex.funny badindex
run /tmp/negative.funny negative

cat >/tmp/pair.funny <<'EOF'
pair(x:int) returns a:int,b:int {a=x;b=x+1;}
main() returns r:int uses p:int,q:int {p,q=pair(3);r=p*10+q;}
EOF
run /tmp/pair.funny pair
javap -classpath /tmp/pair Main
