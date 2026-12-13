#!/bin/bash
set -eu
mkdir -p /tmp/wp /tmp/mc
javac -d /tmp/wp $(find wp/src/main/java -name '*.java'); java -cp /tmp/wp ru.nsu.naboka.Main
javac -d /tmp/mc $(find temporalMc/src/main/java -name '*.java')
for d in 1 2; do java -cp /tmp/mc ru.nsu.naboka.Main /tmp/models$d $d; (cd /tmp/models$d; for s in correct faulty; do spin -a $s.pml; cc -O2 -o pan pan.c; for p in S1 S2 S3 L1 L2; do echo DEPTH:$d SCENARIO:$s PROPERTY:$p; ./pan -a -N $p -w16 -m1000 | grep -E 'errors:|acceptance cycle|assertion violated'; done; done); done
cd IRandOptimizations/peephole
for p in add-zero mul-one bad-copy; do echo CASE:$p; python3 validate.py $p.ir copy.ir; done
