set -eu
java -version
mkdir -p /tmp/classes
javac -d /tmp/classes src/*.java hw6/CheckExamples.java
java -cp /tmp/classes CheckExamples
