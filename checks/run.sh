set -eu
export LC_ALL=C.UTF-8
cd hw-18.11
ghc --version
ghc -package regex-pcre test.hs -o /tmp/test
/tmp/test || echo AUTHOR_TEST_FAILED
cat >/tmp/Independent.hs <<'EOF'
import TextTasks
main = do
 print (extractUrls "<A HREF=\"https://example.org/путь\">x</a><a href=\"https://example.org/мир\">y</a>" == ["https://example.org/путь", "https://example.org/мир"])
 print (extractUrls "<area href=\"https://bad.org\"><a data-href=\"https://bad.org\"><a href=\"http://bad.org\"><a class=\"c\" href=\"https://ok.org\">" == ["https://ok.org"])
 print (extractHeadings "<h2>Привет\nмир</h2><h3>Второй</h3><h2>Unclosed" == ["Привет мир","Второй"])
EOF
ghc -i. -package regex-pcre /tmp/Independent.hs -o /tmp/independent
/tmp/independent
