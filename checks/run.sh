#!/bin/sh
set -eu
java -version
mkdir -p target/classes target/test-classes
find src/main/java -name '*.java' -print > /tmp/main-sources
javac -encoding UTF-8 --release 21 -cp /usr/share/java/asm.jar -d target/classes @/tmp/main-sources
find src/test/java -name '*.java' -print > /tmp/test-sources
javac -encoding UTF-8 --release 21 -cp target/classes:/usr/share/java/asm.jar:/usr/share/java/junit-platform-console-standalone.jar -d target/test-classes @/tmp/test-sources
junit_status=0
java -jar /usr/share/java/junit-platform-console-standalone.jar --class-path target/classes:target/test-classes:/usr/share/java/asm.jar --scan-class-path --details summary --disable-ansi-colors || junit_status=$?
javac -encoding UTF-8 --release 21 -cp target/classes:/usr/share/java/asm.jar -d target/test-classes /checks/IndependentCheck.java
independent_status=0
java -cp target/classes:target/test-classes:/usr/share/java/asm.jar IndependentCheck || independent_status=$?
printf 'STAGE_STATUS junit=%s independent=%s\n' "$junit_status" "$independent_status"
test "$junit_status" -eq 0
test "$independent_status" -eq 0
