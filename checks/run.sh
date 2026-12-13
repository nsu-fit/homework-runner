#!/bin/bash
set -eu
python3 -m unittest discover
python3 test_hw6.py
mkdir -p /tmp/spincheck; cp request.pml /tmp/spincheck/; cd /tmp/spincheck
spin -a request.pml; cc -O2 -o pan pan.c
for p in reply_requested expired_requested one_outcome resolved answered; do echo PROPERTY:$p; ./pan -a -N "$p"; done
spin -t request.pml
