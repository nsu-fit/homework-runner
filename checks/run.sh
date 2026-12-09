set -eu
cd Clojure/lessons
export CLASSPATH=src
cat >/tmp/check.clj <<'EOF'
(require '[lessons.c1 :as c1] '[lessons.c4 :as c4])
(try
  (assert (= #{"ab" "ac" "ba" "bc" "ca" "cb"} (set (c1/perm ["a" "b" "c"] 2))))
  (assert (= 24 (count (c1/perm ["a" "b" "c"] 4))))
  (assert (= [""] (vec (c1/perm ["a"] 0))))
  (assert (empty? (c1/perm ["a"] 2)))
  (println "C1 checks passed")
  (let [out (c4/storage "Product" 0)
        factory (c4/factory 1 1 out "A" 2 "B" 3)
        a (c4/storage "A" 0 factory)
        b (c4/storage "B" 0 factory)
        workers (mapv :worker [a b factory out])]
    (send (:worker a) c4/supply-msg 2)
    (send (:worker b) c4/supply-msg 3)
    (loop [n 0]
      (when (and (zero? @(:storage out)) (< n 100))
        (Thread/sleep 20)
        (recur (inc n))))
    (assert (= 1 @(:storage out)))
    (assert (= 0 @(:storage a) @(:storage b)))
    (doseq [worker workers] (assert (nil? (agent-error worker))))
    (println "C4 multi-input production check passed"))
  (finally (shutdown-agents)))
EOF
clojure /tmp/check.clj
