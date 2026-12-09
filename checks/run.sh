set -eu
ghc --version
ghc -outputdir /tmp/b1 -o /tmp/p1 part1.1.hs part1.2.hs
/tmp/p1
ghc -outputdir /tmp/b2 -o /tmp/p2 part1.1.hs part2.hs
/tmp/p2
cat >/tmp/Check.hs <<'EOF'
module Check where
import qualified Main as M
import Person
import Data.List (permutations)
import Control.Monad (unless)
main = do
  let cases = [p1, Person "A = B" 42 (-0.5), Person "Кавычки \" и \\ " 1 0.1, Person "" 0 0]
  let results = [M.parsePerson (unlines p) == Right x | x <- cases, p <- permutations (lines (M.serializePerson x))]
  print results
  unless (and results) (error "round-trip/order failed")
EOF
ghc -outputdir /tmp/b3 -main-is Check -o /tmp/check part1.1.hs part2.hs /tmp/Check.hs
/tmp/check
echo INDEPENDENT_PASS