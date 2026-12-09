set -eu
cd java/task-x1
java -version
mkdir -p out
find src/main/java -name '*.java' -print > /tmp/sources
javac -encoding UTF-8 -d out @/tmp/sources
cat >/tmp/input.xml <<'EOF'
<people>
<person name="Alex Example"><gender>male</gender></person>
<person name="Alex Example"><gender>male</gender></person>
<person id="P1" name="Parent Example"><children-number>1</children-number><children><child id="P2"/></children></person>
<person id="P1" name="Parent Example"><children><child>Anna Test</child></children></person>
<person id="P2" name="Anna Test"><gender>female</gender></person>
<person id="P3" name="Conflict Example"><gender>male</gender></person>
<person id="P3" name="Conflict Example"><gender>female</gender></person>
</people>
EOF
java -cp out ru.nsu.babich.Main /tmp/input.xml /tmp/output.xml
cat /tmp/output.xml
