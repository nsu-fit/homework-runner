set -eu
cd hw5/models
spin -V
spin -a peterson.pml
gcc -O2 -o /tmp/pan_correct pan.c
for name in p1 p2a p2b p3 p4 p5; do
 echo "PROPERTY $name no fairness"
 /tmp/pan_correct -a -N "$name" | grep -E 'errors:|acceptance cycle|assertion violated|invalid end state'
done
for name in p1 p4 p5; do
 echo "PROPERTY $name weak fairness"
 /tmp/pan_correct -a -f -N "$name" | grep -E 'errors:|acceptance cycle|assertion violated|invalid end state'
done
spin -a peterson_broken.pml
gcc -O2 -o /tmp/pan_broken pan.c
echo "BROKEN P1"
/tmp/pan_broken -a -N p1 | grep -E 'errors:|acceptance cycle|assertion violated|invalid end state'
