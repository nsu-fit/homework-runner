set -eu
cd 'Homework 25.11.2026'
ghc --version
ghc -fforce-recomp Part1.hs -o /tmp/p1
/tmp/p1
ghc -fforce-recomp Part2.hs -o /tmp/p2
/tmp/p2
ghc -ignore-dot-ghci Part2.hs -e 'let n = "name = \"Winnie the Pooh\""; a = "age = 7"; w = "weight = 20.5" in and [fromFormat (unlines ls) == Person "Winnie the Pooh" 7 20.5 | ls <- [[n,a,w],[n,w,a],[a,n,w],[a,w,n],[w,n,a],[w,a,n]]]'
ghc -ignore-dot-ghci Part2.hs -e 'let p = Person "A  B" 7 20.5 in fromFormat (toFormat p) == p'
