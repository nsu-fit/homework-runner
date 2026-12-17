set -eu
spin -V
bash run_all.sh peterson
find . -name '*.pml' -print
