#!/bin/sh
set -eu
python3 --version
z3 --version
python3 validate_peephole.py --emit build/smt
PYTHONPATH=/work python3 /checks/probe.py
