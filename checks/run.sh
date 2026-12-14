set -u
ghc --version
cd 'Homework 18.11.2026'
bash run_tests.sh; echo AUTHOR_RC=$?
for n in 1 2 3 4 5; do
 if ghc -outputdir /tmp/b$n -o /tmp/task$n task$n.hs; then echo BUILD_$n=PASS; else echo BUILD_$n=FAIL; fi
done
mkdir -p /tmp/check; cd /tmp/check
printf '%s\n' '<a href="https://a.org">A</a><a href="https://b.org">B</a>' '<area href="https://not.org">' '<a data-href="https://bad.org">A</a>' '<a href="https://example.org/путь">A</a>' '<h2>Multi' 'line</h2>' >L1.html
if [ -x /tmp/task3 ]; then /tmp/task3; cat Task3.txt; fi
if [ -x /tmp/task4 ]; then /tmp/task4; cat Task4.txt; fi
printf 'Привет Ёё\n' >Task4.txt
if [ -x /tmp/task5 ]; then /tmp/task5 && iconv -f CP866 -t UTF-8 Task5.txt; fi
echo CHECKS_DONE