#!/bin/sh
set -eu
java -version
mkdir -p build
prior=''
for mod in hw1 hw2 hw3 hw4; do
  mkdir -p "build/$mod"
  find "$mod/src/main/java" -name '*.java' -print > "/tmp/sources-$mod.txt"
  javac -encoding UTF-8 -cp "$prior" -d "build/$mod" @"/tmp/sources-$mod.txt"
  prior="/work/build/$mod${prior:+:$prior}"
done
printf 'BUILD source compilation completed without edits\n'
mkdir -p build/tests
find hw4/src/test/java -name '*.java' -print > /tmp/test-sources.txt
javac -encoding UTF-8 -cp "$prior:/usr/share/java/junit-platform-console-standalone.jar" -d build/tests @/tmp/test-sources.txt
if java -jar /usr/share/java/junit-platform-console-standalone.jar --class-path "build/tests:$prior" --scan-class-path --disable-banner --details=summary; then
  printf 'AUTHOR_SUITE exit=0\n'
else
  rc=$?
  printf 'AUTHOR_SUITE exit=%s\n' "$rc"
fi
javac -encoding UTF-8 -cp "$prior" -d build/tests /checks/Probe.java
java -cp "build/tests:$prior" Probe
printf 'CLI ARITHMETIC SAMPLE\n'
java -cp "$prior" Main --ir --cfg --colors --metrics hw4/examples/arith.funny
