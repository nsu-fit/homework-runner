(ns independent-probe
  (:require [clojure.string :as str]))

(def demo-output (with-out-str (load-file "clojure_tasks/taskC6.clj")))
(println "AUTHOR_DEMO_BEGIN")
(print demo-output)
(println "AUTHOR_DEMO_END")
(println "CLOJURE_VERSION" (clojure-version))
(println "JAVA_VERSION" (System/getProperty "java.version"))

(def route-fn (ns-resolve 'taskC6 'route))
(def book-fn (ns-resolve 'taskC6 'book-tickets))
(def starts (var-get (ns-resolve 'taskC6 'restart-counter)))
(reset! starts 0)
(def book-calls (atom 0))
(def outcomes (atom []))

(defn graph [edges]
  (reduce (fn [g [a b p n]] (route-fn g a b p n))
          {:forward {} :backward {}} edges))
(defn book [g a b]
  (swap! book-calls inc)
  (book-fn g a b))
(defn left [g a b] @(get-in g [:forward a b :tickets]))
(defn path-cost [g path]
  (reduce + 0 (map (fn [[a b]] (get-in g [:forward a b :price]))
                   (partition 2 1 path))))
(defn check [label okay details]
  (swap! outcomes conj {:label label :pass (boolean okay)})
  (println "CHECK" label (if okay "PASS" "FAIL") (pr-str details)))

(let [g (graph [["A" "B" 7 2]]) r (book g "A" "B")]
  (check "direct" (and (= 7 (:price r)) (= ["A" "B"] (:path r)) (= 1 (left g "A" "B"))) r)
  (check "shared_ref" (identical? (get-in g [:forward "A" "B" :tickets])
                                 (get-in g [:backward "B" "A" :tickets])) {}))

(let [g (graph [["A" "B" 5 1] ["B" "C" 5 0]]) r (book g "A" "C")]
  (check "atomic_failure" (and (:error r) (= 1 (left g "A" "B")) (= 0 (left g "B" "C")))
         {:result r :remaining [(left g "A" "B") (left g "B" "C")]}))

(let [g (graph [["S" "T" 1 0] ["S" "A" 2 1] ["A" "T" 2 1]]) r (book g "S" "T")]
  (check "available_alternative" (and (= 4 (:price r)) (not (:error r))
                                    (= 0 (left g "S" "A")) (= 0 (left g "A" "T")))
         {:expected-price 4 :actual r :remaining [(left g "S" "T") (left g "S" "A") (left g "A" "T")]}))

(let [g (graph [["S" "T" 1 1] ["S" "A" 2 1] ["A" "T" 2 1]])
      r1 (book g "S" "T") r2 (book g "S" "T")]
  (check "fallback_after_exhaustion" (and (= 1 (:price r1)) (= 4 (:price r2)))
         {:first r1 :second r2 :remaining [(left g "S" "T") (left g "S" "A") (left g "A" "T")]}))

(let [cases (mapv
              (fn [i]
                (let [s (str "S" i) m (str "M" i) t (str "T" i)
                      g (graph [[s t 100 1] [s m 1 1] [m t 1 1]])
                      r (book g s t)]
                  {:edges [[s t 100] [s m 1] [m t 1]]
                   :expected 2 :actual r :actual-path-cost (when (:path r) (path-cost g (:path r)))}))
              (range 64))
      bad (filterv #(not= 2 (get-in % [:actual :price])) cases)
      mismatches (filterv #(not= (get-in % [:actual :price]) (:actual-path-cost %)) cases)]
  (check "minimum_price" (empty? bad) {:cases 64 :failed (count bad) :counterexamples (vec (take 2 bad))})
  (check "price_matches_path" (empty? mismatches) {:cases 64 :failed (count mismatches)
                                                :counterexamples (vec (take 2 mismatches))}))

(let [g (graph [["A" "B" 3 1]]) r (book g "A" "Z")]
  (check "unreachable" (and (:error r) (= 1 (left g "A" "B"))) r)
  (let [same (book g "A" "A")]
    (check "same_endpoint" (and (= 0 (:price same)) (empty? (:path same)) (= 1 (left g "A" "B"))) same)))

(defn contend [g from to n]
  (let [gate (promise)
        workers (mapv (fn [_] (future @gate (book g from to))) (range n))]
    (deliver gate true)
    (mapv #(deref % 10000 ::timeout) workers)))

(let [g (graph [["A" "B" 9 13]])
      results (contend g "A" "B" 80)
      sold (count (filter :path results))]
  (check "concurrent_single_leg" (and (= 13 sold) (= 0 (left g "A" "B"))
                                     (not-any? #{::timeout} results))
         {:calls 80 :sold sold :remaining (left g "A" "B")}))

(let [g (graph [["A" "B" 2 7] ["B" "C" 3 7]])
      results (contend g "A" "C" 80)
      sold (count (filter :path results))]
  (check "concurrent_two_legs" (and (= 7 sold) (= 0 (left g "A" "B")) (= 0 (left g "B" "C"))
                                   (every? #(or (:error %) (= 5 (:price %))) results)
                                   (not-any? #{::timeout} results))
         {:calls 80 :sold sold :remaining [(left g "A" "B") (left g "B" "C")]}))

(let [transaction-calls (dec @book-calls)]
  (check "attempt_counter" (>= @starts transaction-calls)
         {:logical-transaction-calls transaction-calls :body-starts @starts
          :restarts (- @starts transaction-calls)}))
(println "DEMO_METRIC" (pr-str {:printed-transaction-counter (str/includes? demo-output "Total transaction")}))
(println "SUMMARY" (pr-str {:checks (count @outcomes)
                           :passed (count (filter :pass @outcomes))
                           :failed (count (remove :pass @outcomes))}))
(shutdown-agents)
