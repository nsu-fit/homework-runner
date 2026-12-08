set -eu
cd Clojure/lessons
export CLASSPATH=src:test
clojure -e '(require (quote lessons.c2-test) (quote lessons.c3-test) (quote clojure.test)) (let [r (clojure.test/run-tests (quote lessons.c2-test) (quote lessons.c3-test))] (shutdown-agents) (System/exit (if (zero? (+ (:fail r) (:error r))) 0 1)))'
clojure -e '(require (quote lessons.c2) (quote lessons.c3)) (assert (= 48611 (last (take 5000 lessons.c2/primes)))) (doseq [n [1 2 7 32 99] xs [[] [nil false true 0 nil] (range -123 321)]] (assert (= (filter identity xs) (lessons.c3/pfilter identity xs n)))) (assert (= (take 100 (filter odd? (range))) (take 100 (lessons.c3/pfilter odd? (range) 13)))) (println "Independent checks passed") (shutdown-agents)'
