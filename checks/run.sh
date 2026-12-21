set -eu
java -version
mkdir -p /tmp/main /tmp/test
CP='.mvn/project/runtime/funny-runtime.jar:/opt/deps/*'
find src/main/java -name '*.java' >/tmp/mainfiles
javac -encoding UTF-8 -cp "$CP" -d /tmp/main @/tmp/mainfiles
find src/test/java -name '*.java' >/tmp/testfiles
javac -encoding UTF-8 -cp "/tmp/main:$CP" -d /tmp/test @/tmp/testfiles
java --enable-native-access=ALL-UNNAMED -cp "/tmp/main:/tmp/test:$CP" org.junit.platform.console.ConsoleLauncher execute --scan-class-path=/tmp/test --disable-banner
for f in shell_code_test/tests/*.funny; do
 java --enable-native-access=ALL-UNNAMED -cp "/tmp/main:$CP" Main "$f" >/tmp/compile-log
 echo "Compiled $(basename "$f")"
done
find tv_examples -type f | sort
