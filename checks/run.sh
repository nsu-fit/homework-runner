set -eu
spin -V
sh examples/hw5/run.sh
for f in examples/hw5/logs/*txt; do
 case "$f" in *trail*) continue;; esac
 echo "=== $(basename "$f")"; grep -E 'errors:|states, stored|depth reached|acceptance cycle|invalid end state|assertion violated' "$f" || true
done
# independently run the original models with no partial-order reduction
for model in protocol protocol_broken; do
 mkdir -p "/tmp/$model"; cp "examples/hw5/$model.pml" "/tmp/$model/"
 (cd "/tmp/$model"; spin -a "$model.pml"; cc -O2 -DNOREDUCE -o pan pan.c
 for claim in p1 p2 p3 p4 p5; do
 echo "INDEPENDENT $model $claim"; ./pan -a -N "$claim" | grep -E 'errors:|states, stored|depth reached|acceptance cycle|assertion violated'
 done)
done
