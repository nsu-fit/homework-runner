set -eu
java -version
cd hw3-hw4
mkdir -p /tmp/gen /tmp/classes
cup -parser parser -symbols sym -destdir /tmp/gen src/main/cup/parser.cup
jflex -d /tmp/gen src/main/flex/funny.flex
find src/main/java src/test/java /tmp/gen -name '*.java' > /tmp/sources
javac -encoding UTF-8 -cp '/usr/share/java/*' -d /tmp/classes @/tmp/sources
java -jar /usr/share/java/junit-platform-console-standalone.jar --class-path "/tmp/classes:src/test/resources:/usr/share/java/cup_runtime.jar" --scan-class-path
cat >/tmp/branch.funny <<'EOF'
main(x:int) returns r:int uses a:int {
a = 5;
if (x>0) { r=a; } else { r=9; }
}
EOF
cat >/tmp/constant.funny <<'EOF'
main() returns r:int { if (1<2) { r=5; } else { r=9; } }
EOF
cat >/tmp/loop.funny <<'EOF'
main(x:int) returns r:int uses i:int { i=0; r=0; while(i<x) { r=r+i; i=i+1; } }
EOF
for f in /tmp/branch.funny /tmp/constant.funny /tmp/loop.funny; do
echo "TEST $f"; java -cp '/tmp/classes:/usr/share/java/*' tvdsl.hw4.Main "$f" --opt
done
cat >/tmp/collision.funny <<'EOF'
main() returns r:int uses t0:int { t0=7; r=1+2; r=r+t0; }
EOF
cat >/tmp/div.funny <<'EOF'
main(x:int) returns r:int { r=(7/x)*0; }
EOF
for f in /tmp/collision.funny /tmp/div.funny; do echo "TEST $f"; java -cp '/tmp/classes:/usr/share/java/*' tvdsl.hw4.Main "$f" --opt; done
