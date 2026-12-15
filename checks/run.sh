set -eu
ghc --version
cd 'Homework 18.11.2026'
mkdir -p /tmp/compiler /tmp/check
printf '#!/bin/sh\nexec /usr/bin/ghc -dynamic "$@"\n' >/tmp/compiler/ghc
chmod +x /tmp/compiler/ghc
PATH=/tmp/compiler:$PATH bash run_tests.sh || echo AUTHOR_TESTS_FAILED
ghc -dynamic -outputdir /tmp/b3 -o /tmp/task3 task3.hs
cd /tmp/check
cat >L1.html <<'EOF'
<area href="https://bad.example/a"><a data-href="https://bad.example/b">
<a href="https://example.org/путь"><A HREF="https://пример.испытание/тест">
<a href="http://example.org/"><a
 class="x" href="https://example.org/2">
EOF
/tmp/task3
printf 'https://example.org/путь\nhttps://пример.испытание/тест\nhttps://example.org/2\n' > expected
diff -u expected Task3.txt
echo INDEPENDENT_TEXT3_PASS
