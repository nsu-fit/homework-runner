set -eu
for d in hw2 hw3 hw4 t0; do
 echo TESTS $d
 python -m unittest discover -s "$d/tests" -v || echo "FAILED $d"
done
