set -eu
cd clojure-tasks
export CLASSPATH=src
clojure -e '(require (quote clojure-tasks.task-c4)) (let [s clojure-tasks.task-c4/simulate] (doseq [[ore lumber expected] [[100 50 {:clocks 10 :safes 10}] [30 50 {:clocks 3 :safes 3}] [0 0 {:clocks 0 :safes 0}]]] (dotimes [_ 5] (let [r (s ore lumber)] (assert (= expected (:produced r))) (assert (every? #(>= % 0) (vals (:stock r)))))) (println "C4" ore lumber expected))) (shutdown-agents)'
