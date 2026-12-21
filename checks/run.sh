set -eu
cd block4
ghc --version
ghc -isrc -outputdir /tmp/spec -o /tmp/spec-test test/Spec.hs
/tmp/spec-test
for app in CountLt EveryThird ExtractUrls ExtractHeaders ToCp866; do
 ghc -isrc -outputdir /tmp/$app -o /tmp/$app-bin app/$app.hs
done
for app in CountLt EveryThird ExtractUrls ExtractHeaders ToCp866; do echo "$app compiled"; done
grep -o '<' L1.html | wc -l

test "$(/tmp/CountLt-bin L1.html)" = "$(grep -o '<' L1.html | wc -l | tr -d ' ')"
printf '%s\n' a b c d e f g > /tmp/lines
/tmp/EveryThird-bin /tmp/lines /tmp/third
printf 'c\nf\n' >/tmp/expected
cmp /tmp/expected /tmp/third
cat >/tmp/synthetic.html <<'EOF'
<A title="x" HREF="https://example.test/Р">x</A>
<a data-href="https://not.test">x</a>
<area href="https://not.test">x</area>
<h2>Привет
  мир</h2>
<h3>не закрыт
<H4>Работа</H4>
EOF
/tmp/ExtractUrls-bin /tmp/synthetic.html /tmp/urls
printf 'https://example.test/Р\n' >/tmp/expected
cmp /tmp/expected /tmp/urls
/tmp/ExtractHeaders-bin /tmp/synthetic.html /tmp/headers
printf '<h2>Привет мир</h2>\n<H4>Работа</H4>\n' >/tmp/expected
cmp /tmp/expected /tmp/headers
/tmp/ToCp866-bin /tmp/headers /tmp/cp866
iconv -f UTF-8 -t CP866 /tmp/headers >/tmp/expected
cmp /tmp/expected /tmp/cp866
echo '5 independent CLI checks passed'
