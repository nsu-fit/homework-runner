set -eu
cd clojure-tasks
export CLASSPATH=src
clojure -e '(require (quote clojure-tasks.task-c5)) (doseq [n [4 5] mode [:atomic :livelock]] (let [r (clojure-tasks.task-c5/simulate {:philosophers n :rounds 8 :think-ms 0 :dine-ms 1 :mode mode}) expected (if (= mode :atomic) 8 0)] (prn r) (assert (= (vec (repeat n expected)) (:meals r))) (assert (= (vec (repeat n (* 2 expected))) (:fork-uses r))) (assert (>= (:stm-restarts r) 0)))) (shutdown-agents)'
