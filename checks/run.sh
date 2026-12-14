set -eu
python3 --version
java -version
python3 -m pytest -q
python3 /checks/probe.py
