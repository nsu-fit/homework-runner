set -eu
java -version
g++ --version
make -j2 test-final
make -j2 test-hw6
