set -eu
cd Clojure
export CLASSPATH=src:test
java -version
clojure -e '(require (quote tasks.c3-test) (quote tasks.c3) (quote clojure.test)) (let [r (clojure.test/run-tests (quote tasks.c3-test))] (when (pos? (+ (:fail r) (:error r))) (System/exit 1))) (assert (= (vec (filter #(zero? (mod % 7)) (range 137))) (vec (tasks.c3/parallel-filter #(zero? (mod % 7)) (range 137) 9 3)))) (assert (= [0 7 14 21 28] (vec (take 5 (tasks.c3/parallel-filter #(zero? (mod % 7)) (range) 8 3))))) (tasks.c3/benchmark) (shutdown-agents)'