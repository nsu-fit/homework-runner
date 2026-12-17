set -eu
spin -V
cd hw5/models
spin -a peterson.pml
gcc -O2 -o pan pan.c
for p in p1 p2a p2b p3 p4 p5; do echo "$p"; ./pan -a -N "$p" | grep -E 'errors:|states, stored'; done
spin -a peterson.pml
gcc -O2 -DNOREDUCE -o pan pan.c
for p in p1 p4 p5; do echo "fair $p"; ./pan -a -f -N "$p" | grep -E 'errors:|states, stored'; done
spin -a peterson_broken.pml
gcc -O2 -o pan pan.c
./pan -a -N p1 | grep -E 'errors:|states, stored'
