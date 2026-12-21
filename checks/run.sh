set -eu
mkdir -p resources
cat >resources/people.xml <<'EOF'
<people><person id="P1" name="Alex Smith"><gender>M</gender><son id="P2"/><children-number value="1"/></person><person id="P2" name="Bob Smith"><gender>M</gender></person><person id="P1"><gender>F</gender></person><person id="P3" name="Chris Smith"><children-number value="2"/></person></people>
EOF
javac -encoding UTF-8 -d /tmp/out X1/src/X1.java
java -cp /tmp/out X1
cat structured_persons.xml
