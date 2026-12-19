set -eu
cd C5
CLASSPATH=src:test clojure -e "(require 'c5.core-test 'c5.core) (let [r (clojure.test/run-tests 'c5.core-test)] (when (pos? (+ (:fail r) (:error r))) (System/exit 1))) (doseq [n [2 4 5 7]] (let [r (c5.core/simulate n 0 0 100)] (assert (= (:uses r) (vec (repeat n 200)))) (println n r))) (doseq [n [4 5]] (assert (= (vec (repeat n 0)) (:uses (c5.core/simulate n 0 0 10 true))))) (shutdown-agents)"
