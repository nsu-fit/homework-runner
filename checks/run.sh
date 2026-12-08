set -eu
cd funny-lexer
java -version
mkdir -p /tmp/main /tmp/tests
find src/main/java -name '*.java' >/tmp/mainfiles
javac -encoding UTF-8 -cp '/usr/share/java/*' -d /tmp/main @/tmp/mainfiles
find src/test/java -name '*.java' >/tmp/testfiles
javac -encoding UTF-8 -cp '/usr/share/java/*:/tmp/main' -d /tmp/tests @/tmp/testfiles
java -jar /usr/share/java/junit-platform-console-standalone.jar --class-path /tmp/main:/tmp/tests:src/test/resources --scan-class-path --details summary
java -cp /tmp/main funny.IrMain examples/hw4-demo.funny

cat >/tmp/wrap.funny <<'EOF'
function f() returns r:int uses x {
x = 2147483647 + 1;
if (x < 0) { r=1; } else { r=2; }
}
function g() returns r:int uses x {
x = 65536 * 65536;
if (x == 0) { r=1; } else { r=2; }
}
EOF
java -cp /tmp/main funny.IrMain /tmp/wrap.funny
