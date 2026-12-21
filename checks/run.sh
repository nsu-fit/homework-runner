set -eu
java -version
mkdir -p /tmp/out target
find src/main/java src/test/java -name '*.java' >/tmp/sources
javac -encoding UTF-8 -cp '/deps/*:.mvn/project/runtime/funny-runtime.jar' -d /tmp/out @/tmp/sources
CP='/tmp/out:/deps/*:.mvn/project/runtime/funny-runtime.jar'
java -cp "$CP" org.junit.platform.console.ConsoleLauncher execute --scan-class-path=/tmp/out --disable-banner --details=summary --include-classname='.*Test'
for f in shell_code_test/tests/array_write_extend.funny shell_code_test/tests/arithmetic_precedence.funny; do
 java -cp "$CP" Main "$f" --show=none --run
done
cat >/tmp/independent.funny <<'EOF'
triple(a:int) returns x:int,y:int,z:int { x=a; y=a+1; z=a+2; }
main() returns r:int uses x:int,y:int,z:int { x,y,z=triple(5); r=x*100+y*10+z; }
EOF
java -cp "$CP" Main /tmp/independent.funny --show=none --run
