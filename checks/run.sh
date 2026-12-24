set -eu
cd hw-18.11
ghc --version
runghc test.hs
cat >/tmp/Independent.hs <<'EOF'
import TextTasks
import Control.Monad (unless)
main = do
  let check n a b = unless (a == b) (error n) >> putStrLn (n ++ " OK")
  check "links" (extractUrls "<area href=\"https://bad.example\"><a data-href=\"https://bad.example\"><A class=\"x\" HREF=\"https://ok.example/path\"><a href=\"http://bad.example\"><a href=\"https://ok.example/second\">") ["https://ok.example/path","https://ok.example/second"]
  check "headings" (extractHeadings "<H2>Two\nwords</H2><h3 class=\"x\">A\r\n B</h3><h5>Unclosed") ["Two words","A B"]
EOF
runghc -i. /tmp/Independent.hs
