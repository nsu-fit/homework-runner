set -eu
java -version
mkdir -p /tmp/classes
find funny-lexer/src/main/java funny-parser/src/main/java funny-analyzer/src/main/java funny-ir/src/main/java -name '*.java' >/tmp/sources
javac -d /tmp/classes @/tmp/sources
java -cp /tmp/classes org.example.IrTests 400
