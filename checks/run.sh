set -eu
export CLASSPATH=src:test
clojure -m lab-c5.core-test
clojure -e '(require (quote lab-c5.core)) (doseq [n [2 3 4 5 7] i (range 3)] (let [r (lab-c5.core/simulate n 0 1 12)] (assert (= (repeat n 12) (:meals-by-philosopher r))) (assert (= (repeat n 24) (:fork-uses r))))) (println :independent-pass) (shutdown-agents)'
