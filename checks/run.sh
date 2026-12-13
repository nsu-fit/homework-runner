#!/bin/bash
set -eu
python3 -m pytest -q
sh verification/hw5/check.sh
python3 -m verification.hw6.check
