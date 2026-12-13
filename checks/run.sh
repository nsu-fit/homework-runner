set -eu
mkdir -p /tmp/classes
find java/task-x1/src/main/java -name '*.java' > /tmp/sources
javac -d /tmp/classes @/tmp/sources
cat >/tmp/input.xml <<'EOF'
<people>
<person name="Alex Test"><gender value="male"/></person>
<person name="Alex Test"><children><child value="P2"/></children><children-number value="1"/></person>
<person name="Alex Test"><children><child value="Anna Test"/></children></person>
<person id="P2" name="Anna Test"><gender value="female"/></person>
<person id="P3" name="Chris Test"><gender value="male"/></person>
<person id="P3" name="Chris Test"><gender value="female"/></person>
</people>
EOF
java -cp /tmp/classes ru.nsu.babich.Main /tmp/input.xml /tmp/output.xml
cat /tmp/output.xml
