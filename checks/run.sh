set -eu
cd hw3-hw4-fin
java -version
mkdir -p target/generated-sources target/classes target/test-classes
cup -destdir target/generated-sources -parser parser src/main/cup/parser.cup
jflex -d target/generated-sources src/main/flex/funny.flex
CP=$(find /usr/share/java -name '*.jar' | paste -sd:)
JAR=$(find . .. -name funny-runtime.jar | head -1)
CP=$CP:$JAR
javac -encoding UTF-8 -cp "$CP" -d target/classes $(find src/main/java target/generated-sources -name '*.java')
javac -encoding UTF-8 -cp "$CP:target/classes" -d target/test-classes $(find src/test/java -name '*.java')
java -cp "$CP:target/classes:target/test-classes:src/test/resources" org.junit.platform.console.ConsoleLauncher --scan-class-path
