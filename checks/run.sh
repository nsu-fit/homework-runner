set -eu
ghc --version
ghc-pkg list pcre-heavy
cd 'Homework 18.11.2026'
mkdir -p /tmp/compiler /tmp/check
printf '#!/bin/sh\nexec /usr/bin/ghc -dynamic "$@"\n' >/tmp/compiler/ghc
chmod +x /tmp/compiler/ghc
PATH=/tmp/compiler:$PATH bash run_tests.sh || echo AUTHOR_TESTS_FAILED
ghc -dynamic -outputdir /tmp/b4 -o /tmp/task4 task4.hs
cd /tmp/check
cat >L1.html <<'EOF'
<h1>Первый</h1><H2>Второй</H2>
<h3>Multi
line</h3>
<h4>Один   два</h4>
<h5>Открытый
<h6>Последний</h6>
EOF
/tmp/task4
cat Task4.txt
