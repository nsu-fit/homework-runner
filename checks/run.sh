set -eu
python3 --version
java -version
python3 verify.py --nusmv NuSMV
python3 funny_main.py examples/arrays.funny --run grow
python3 funny_main.py examples/showcase.fn --run pair --args '[3]'
