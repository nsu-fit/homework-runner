set -eu
java -version
mkdir -p out
javac -encoding UTF-8 -d out *.java
java -cp out org.example.Main
cat > Demo.funny <<'EOF'
pair() returns a:int, b:int { a = 1; b = 2; }
value() returns r:int uses x,y { x,y=pair(); r=x+y; }
EOF
java -cp out org.example.FunnyCompiler compile Demo.funny Demo out
cat > RunDemo.java <<'EOF'
class RunDemo { public static void main(String[] args) { if (Demo.value()!=3) throw new AssertionError(); System.out.println("JVM tuple check passed"); } }
EOF
java -Xverify:all -cp out RunDemo.java
