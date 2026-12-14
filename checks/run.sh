set -eu
java -version
mkdir -p /tmp/classes /tmp/canonical /tmp/emitted
find funny-lexer/src/main/java funny-parser/src/main/java funny-analyzer/src/main/java funny-ir/src/main/java -name '*.java' >/tmp/sources
javac -d /tmp/classes @/tmp/sources
java -cp /tmp/classes org.example.IrTests 400
cat >/tmp/independent.funny <<'EOF'
grow() returns a:int[] { a[0]=42; a[3]=17; }
pair(x:int) returns a:int,b:int { a=x+1; b=x-1; }
swapped(x:int) returns a:int,b:int { b,a=pair(x); }
EOF
java -cp /tmp/classes org.example.Jvm /tmp/independent.funny -o /tmp/emitted --class Independent --run grow --expect '[42, 0, 0, 17]'
java -cp /tmp/classes org.example.Jvm /tmp/independent.funny -o /tmp/emitted --class Independent --run swapped 7 --expect '[6, 8]'
javap -c -s -classpath /tmp/emitted Independent
echo INDEPENDENT_FINISH