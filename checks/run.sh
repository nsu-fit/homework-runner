set -u
ghc --version
cd hw-18.11
mkdir -p /tmp/check
ghc -v0 -outputdir /tmp/bt -o /tmp/test test.hs && /tmp/test || echo AUTHOR_TEST_FAILED
for n in 1 2 3 4 5 6; do ghc -v0 -outputdir /tmp/b$n -o /tmp/task$n task$n.hs || echo BUILD_FAIL_$n; done
cd /tmp/check
cat >L1.html <<'EOF'
<h1>Ёж</h1>
<area href="https://bad.example/a">
<a data-href="https://bad.example/b">
<A HREF="https://ok.example/путь">
<a href="http://bad.example/">
<h2>Два
слова</h2>
<a href="https://ok.example/2">
EOF
for n in 1 2 3 4 5 6; do if test -x /tmp/task$n; then /tmp/task$n && echo RUN_OK_$n || echo RUN_FAIL_$n; fi; done
printf '10\n' >/tmp/expected1
echo EXPECTED_COUNT; tr -cd '<' <L1.html | wc -c
echo THIRD_LINES; sed -n '3~3p' L1.html >/tmp/expected2; diff -u /tmp/expected2 every_third_line.txt || true
echo URLS; cat urls.txt
echo HEADINGS; cat headings_utf8.txt
for f in headings_cp866.txt headings_cp1251.txt headings_koi8r.txt; do if test -f "$f"; then echo "$f"; od -An -tx1 "$f"; else echo "MISSING $f"; fi; done
