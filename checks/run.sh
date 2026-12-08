set -eu
clojure -e '(assert (= 6 (reduce + [1 2 3])))'
test "$(id -u)" = 65534
test ! -e /var/run/docker.sock
! touch /submission/probe
printf 'sandbox smoke passed\n'
