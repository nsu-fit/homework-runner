set -eu
spin -V
spin -a peterson.pml
gcc -O2 -o pan pan.c
for p in mutual_exclusion p0_enters_only_after_request p1_enters_only_after_request every_request_is_served every_critical_section_ends; do
echo "$p"
case "$p" in every*) ./pan -a -f -N "$p" >/tmp/result;; *) ./pan -a -N "$p" >/tmp/result;; esac
cat /tmp/result
grep -E 'errors: 0([[:space:]]|$)' /tmp/result
done
spin -a peterson_buggy.pml
gcc -O2 -o pan pan.c
./pan -a -f >/tmp/bug
cat /tmp/bug
grep -E 'errors: [1-9][0-9]*' /tmp/bug
spin -t peterson_buggy.pml
