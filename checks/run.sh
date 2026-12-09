set -eu
ghc --version
if ghc -outputdir /tmp/b -o /tmp/p part1.2.hs; then echo DEFAULT_BUILD_PASS; else echo DEFAULT_BUILD_FAIL; fi
ghc -outputdir /tmp/b1 -o /tmp/p1 part1.1.hs part1.2.hs
/tmp/p1
ghc -outputdir /tmp/b2 -o /tmp/p2 part1.1.hs part2.hs
/tmp/p2
ghc -e 'print (all ((== Right p1) . parsePerson . unlines) (Data.List.permutations (lines (serializePerson p1))))' part1.1.hs part2.hs
ghc -e 'print (parsePerson "name = \"A = B\"\nage = 42\nweight = -0.5" == Right (Person "A = B" 42 (-0.5)))' part1.1.hs part2.hs