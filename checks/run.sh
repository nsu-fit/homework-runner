set -eu
cd 'Homework 25.11.2026'
ghc --version
ghc -o /tmp/p1 Part1.hs
/tmp/p1
ghc -o /tmp/p2 Part2.hs
/tmp/p2
ghc -ignore-dot-ghci Part2.hs -e 'if and [fromFormat (unlines ls) == p | p <- [Person "A  B" 7 20.5, Person "Иван  Иванов = \"X\"" 0 0.125, Person "" 99 100.0], ls <- Data.List.permutations (lines (toFormat p))] then putStrLn "PASS" else error "FAIL"'
