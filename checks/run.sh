set -eu
export CLASSPATH=src:test
clojure -m task-c6-test
clojure -e '(require (quote task-c6)) (dotimes [_ 10] (let [m (-> task-c6/empty-map (task-c6/route "A" "B" 1 3) (task-c6/route "B" "C" 1 2) (task-c6/route "A" "C" 4 1)) rs (doall (map deref (doall (repeatedly 10 #(future (task-c6/book-tickets m "A" "C"))))))] (assert (= {2 2 4 1 nil 7} (frequencies (map :price rs)))))) (println :independent-pass) (shutdown-agents)'
