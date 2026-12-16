set -eu
ghc --version
check() { printf '%s: ' "$1"; ghc -ignore-dot-ghci "$2" -e "$3"; }
check 2.1 block2/2_1.hs 'and [allEqual ([]::[Int]),allEqual [1],allEqual [2,2,2],not (allEqual [1,2]),not (allEqual (1:2:undefined))]'
check 2.2 block2/2_2.hs 'take 5 pythTriples == [(3,4,5),(6,8,10),(5,12,13),(9,12,15),(8,15,17)]'
check 2.3 block2/2_3.hs 'take 4 primPythTriples == [(3,4,5),(5,12,13),(8,15,17),(7,24,25)]'
check 2.4 block2/2_4.hs 'take 3 perfect == [6,28,496]'
check 2.5 block2/2_5.hs 'take 10 cantor == [(1,1),(1,2),(2,1),(1,3),(2,2),(3,1),(1,4),(2,3),(3,2),(4,1)]'
check 2.6 block2/2_6.hs 'abs (minDistance [(0,0),(3,4),(4,4)] - 1) < 1e-10 && minDistance [(1,2),(1,2),(0,0)] == 0'
check 3.1 block3/main.hs 'and [f1 [] == 0,f1 [0,2,0,1] == 3,f1 [3,2,1] == 0,f1 [0..1000] == 1001]'
check 3.2 block3/main.hs 'f2 [1,4,4,6] [2,2,4,6,8] == [1,2,2,4,4,4,6,6,8] && f2 ["a","c"] ["b","c"] == ["a","b","c","c"] && f2 ([]::[Int]) [1] == [1]'
check 3.3 block3/main.hs 'count 1 [1,2,1,1] == 3 && count 1 [] == 0 && count "a" ["b","a"] == 1'
check 3.4 block3/main.hs 'and [majority ([]::[Int]) == Nothing,majority [3,3,4,2,4,4,2,4,4] == Just 4,majority [3,3,4,2,4,4,2,4] == Nothing, majority2 [3,3,4,2,4,4,2,4,4] == Just 4,majority2 ([]::[Int]) == Nothing,majority2 [1,2] == Nothing]'
