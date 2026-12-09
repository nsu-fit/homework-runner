set -eu
cd Task_Clojure
export CLASSPATH=.
clojure -e '(println (clojure-version) (System/getProperty "java.version"))'
timeout 100s clojure -e '(require (quote task-c4)) (task-c4/start) (dotimes [i 4] (Thread/sleep 18000) (println :sample (* 18 (inc i)) :safe @(get task-c4/safe-storage :storage) :clock @(get task-c4/cuckoo-clock-storage :storage))) (println :agent-errors (mapv #(agent-error (:worker %)) [task-c4/safe-factory task-c4/cuckoo-clock-factory task-c4/gears-factory task-c4/metal-factory task-c4/ore-storage task-c4/lumber-storage])) (System/exit 0)'