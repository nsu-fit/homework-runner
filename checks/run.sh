set -eu
cd block4
ghc --version
ghc -isrc -outputdir /tmp/spec -o /tmp/spec-run test/Spec.hs
/tmp/spec-run
for f in app/*.hs; do
 n=$(basename "$f" .hs)
 ghc -isrc -outputdir "/tmp/$n-obj" -o "/tmp/$n" "$f"
done

test "$(/tmp/CountLt L1.html)" = "$(tr -cd '<' <L1.html | wc -c | tr -d ' ')"
/tmp/EveryThird L1.html /tmp/third
awk 'NR%3==0' L1.html >/tmp/expected
diff -u /tmp/expected /tmp/third
cat >/tmp/input.html <<'EOF'
<a class='x' HREF="https://example.test/Пример">A</a>
<a data-href="https://wrong.test">B</a>
<area href="https://wrong2.test">
<H3>Работа
с текстом</H3>
<h4>Итог</h4>
EOF
/tmp/ExtractUrls /tmp/input.html /tmp/urls
printf '%s\n' 'https://example.test/Пример' >/tmp/urls-expected
diff -u /tmp/urls-expected /tmp/urls
/tmp/ExtractHeaders /tmp/input.html /tmp/headers
printf '%s\n' '<H3>Работа с текстом</H3>' '<h4>Итог</h4>' >/tmp/headers-expected
diff -u /tmp/headers-expected /tmp/headers
/tmp/ToCp866 /tmp/headers /tmp/cp866
iconv -f UTF-8 -t CP866 /tmp/headers-expected >/tmp/cp-expected
cmp /tmp/cp866 /tmp/cp-expected
echo '5 CLI independent checks passed'
