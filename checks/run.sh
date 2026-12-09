set -u
cd Task_Clojure
export CLASSPATH=.
clojure -e '(println (clojure-version) (System/getProperty "java.version"))'
timeout 60s clojure run_tests.clj
echo AUTHOR_EXIT=$?
timeout 60s clojure -e '(require (quote task-c1) (quote task-c2) (quote task-c3) (quote task-c5) (quote task-c6)) (println :c1 (count (task-c1/strings-without-neighbours ["a" "b" "c"] 4))) (println :c2 (last (take 1000 task-c2/primes))) (println :c3 (take 20 (task-c3/parallel-filter even? (range) 8 4))) (println :benchmark (task-c3/benchmark 80 10)) (println :c5-odd (task-c5/simulate {:philosophers 5 :rounds 4 :transaction-delay-ms 1})) (println :c5-even (task-c5/simulate {:philosophers 6 :rounds 4 :transaction-delay-ms 1})) (println :c6 (task-c6/run)) (shutdown-agents)'
echo INDEPENDENT_EXIT=$?
cat >/tmp/check4.clj <<'EOF'
(require '[task-c4 :as c])
(defn race []
  (let [lo (c/storage "L" 0) ro (c/storage "R" 0)
        l (c/factory 1 0 lo "Ore" 4)
        r (c/factory 1 0 ro "Ore" 4)
        ore (c/storage "Ore" 0 l r)]
    (dotimes [_ 4] (send (:worker ore) c/supply-msg 2))
    (await (:worker ore))
    (await (:worker l) (:worker r))
    (await (:worker lo) (:worker ro))
    [@(:storage lo) @(:storage ro) @(:storage ore)]))
(println :scarce-results (frequencies (repeatedly 50 race)))
(shutdown-agents)
EOF
timeout 60s clojure /tmp/check4.clj
echo C4_STRESS_EXIT=$?