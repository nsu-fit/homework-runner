set -eu
cd 'Homework 25.11.2026'
ghc --version
ghc -fforce-recomp Part1.hs -o /tmp/p1
/tmp/p1
ghc -fforce-recomp Part2.hs -o /tmp/p2
/tmp/p2
ghc -ignore-dot-ghci Part2.hs -e 'and [fromFormat (unlines ls) == Person "Winnie the Pooh" 7 20.5 | ls <- Data.List.permutations ["name = \\"Winnie the Pooh\\"","age = 7","weight = 20.5"]]' 
