set -eu
cd C6
CLASSPATH=src:test clojure -e "(require 'task-c6-test 'task-c6) (let [r (clojure.test/run-tests 'task-c6-test)] (when (pos? (+ (:fail r) (:error r))) (System/exit 1))) (dotimes [_ 10] (let [m (-> task-c6/empty-map (task-c6/route :a :b 1 1) (task-c6/route :b :c 1 1) (task-c6/route :a :c 5 1)) jobs (doall (repeatedly 5 #(future (task-c6/book-tickets m :a :c)))) results (mapv deref jobs)] (assert (= [2 5] (sort (keep :price results)))) (assert (every? zero? (for [x (vals (:forward m)) y (vals x)] @(:tickets y)))))) (println :independent-ok) (shutdown-agents)"
