set -eu
cd block4
ghc --version
ghc -isrc -outputdir /tmp/spec -o /tmp/spec-run test/Spec.hs
/tmp/spec-run
for f in app/*.hs; do
 n=$(basename "$f" .hs)
 ghc -isrc -outputdir "/tmp/$n-obj" -o "/tmp/$n" "$f"
done
for f in app/*.hs; do echo "$f"; head -80 "$f"; done
