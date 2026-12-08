set -eu
cd model_checking_HW5
spin -V
spin -a abp_model.pml
gcc -O2 -w -o pan pan.c
for p in P1_order_integrity P2_bit_sync P3_bounded_delivery P4_ack_response P5_eventual_completion; do
  echo "PROPERTY $p"
  case "$p" in P4*|P5*) ./pan -a -f -N "$p" > /tmp/result ;; *) ./pan -a -N "$p" > /tmp/result ;; esac
  cat /tmp/result
  grep -E 'errors: 0([[:space:]]|$)' /tmp/result
done
gcc -O2 -w -DNOREDUCE -o pan pan.c
./pan -a -N P1_order_integrity > /tmp/result
cat /tmp/result
grep -E 'errors: 0([[:space:]]|$)' /tmp/result
spin -a abp_buggy.pml
gcc -O2 -w -o pan pan.c
./pan -a > /tmp/bug
cat /tmp/bug
grep -E 'errors: [1-9][0-9]*' /tmp/bug
test -f abp_buggy.pml.trail
spin -t abp_buggy.pml
echo "Expected counterexample confirmed"
