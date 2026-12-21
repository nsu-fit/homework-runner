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
