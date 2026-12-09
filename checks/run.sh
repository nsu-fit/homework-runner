set -u
ghc --version
cd 'Homework 18.11.2026'
for n in 1 2 3 4 5; do
 if ghc -outputdir /tmp/b$n -o /tmp/task$n task$n.hs; then echo BUILD_$n=PASS; else echo BUILD_$n=FAIL; fi
done
for n in 1 2 3 4; do if [ -x /tmp/task$n ]; then /tmp/task$n && echo ORIGINAL_$n=PASS; fi; done
printf '%s\n' '<h1>One</h1>' '<H6>Six</H6>' '<a href="https://a.org">A</a><a href="https://b.org">B</a>' '<area href="https://not.org">' '<a data-href="https://bad.org">A</a>' '<h2>Multi' 'line</h2>' >L1.html
for n in 1 2 3 4; do if [ -x /tmp/task$n ]; then /tmp/task$n && echo SYNTHETIC_$n=PASS; fi; done
for f in Task2.txt Task3.txt Task4.txt; do if [ -f "$f" ]; then echo "$f"; cat "$f"; fi; done
printf 'Привет Ёё\n' >Task4.txt
if [ -x /tmp/task5 ]; then /tmp/task5 && iconv -f CP866 -t UTF-8 Task5.txt; fi
echo CHECKS_DONE