set -eu
cd funny-lexer
java -version
mkdir -p /tmp/main /tmp/tests
find src/main/java -name '*.java' >/tmp/mainfiles
javac -encoding UTF-8 -cp '/usr/share/java/*' -d /tmp/main @/tmp/mainfiles
find src/test/java -name '*.java' >/tmp/testfiles
javac -encoding UTF-8 -cp '/usr/share/java/*:/tmp/main' -d /tmp/tests @/tmp/testfiles
java -Xverify:all -cp '/usr/share/java/*:/tmp/main:/tmp/tests:src/test/resources' org.junit.platform.console.ConsoleLauncher --scan-class-path --details summary
