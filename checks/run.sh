set -eu
cd hw-18.11
ghc --version
runghc test.hs || echo AUTHOR_TESTS_FAILED
cat >/tmp/Independent.hs <<'EOF'
import TextTasks
main = do
  let check n a b = putStrLn (n ++ if a == b then " OK" else " FAIL: " ++ show a ++ " expected " ++ show b)
  check "links ASCII" (extractUrls "<area href=\"https://bad.example\"><a data-href=\"https://bad.example\"><A class=\"x\" HREF=\"https://ok.example/path\"><a href=\"http://bad.example\"><a href=\"https://ok.example/second\">") ["https://ok.example/path","https://ok.example/second"]
  check "links UTF8" (extractUrls "<A HREF=\"https://ok.example/путь\"><a href=\"https://ok.example/second\">") ["https://ok.example/путь","https://ok.example/second"]
  check "headings ASCII" (extractHeadings "<H2>Two\nwords</H2><h3 class=\"x\">A\r\n B</h3><h5>Unclosed") ["Two words","A B"]
  check "headings UTF8" (extractHeadings "<h2>Привет\nмир</h2><h3>Второй</h3>") ["Привет мир","Второй"]
EOF
runghc -i. /tmp/Independent.hs
