set -eu
cd Task_Clojure
export CLASSPATH=.
clojure run_tests.clj
clojure -e '(require (quote task-c1) (quote task-c2) (quote task-c3) (quote task-c4) (quote task-c5) (quote task-c6)) (println :c1 (count (task-c1/strings-without-neighbours ["a" "b" "c"] 4))) (println :c2 (last (take 1000 task-c2/primes))) (println :c3 (take 20 (task-c3/parallel-filter even? (range) 8 4))) (println :benchmark (task-c3/benchmark 80 10)) (println :c5 (task-c5/simulate {:philosophers 5 :rounds 4 :transaction-delay-ms 1})) (println :c5-even (task-c5/simulate {:philosophers 6 :rounds 4 :transaction-delay-ms 1})) (println :c6 (task-c6/run)) (shutdown-agents)' 
echo CHECKS_DONE