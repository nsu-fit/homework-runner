set -u
ghc --version
cd hw-18.11
for n in 1 2 3 4 5 6; do if ghc -outputdir /tmp/b$n -o /tmp/task$n task$n.hs; then echo BUILD_$n=PASS; else echo BUILD_$n=FAIL; fi; done
runghc test.hs
for n in 1 2 3 4 5 6; do if [ -x /tmp/task$n ]; then /tmp/task$n && echo ORIGINAL_$n=PASS; fi; done
printf '%s\n' '<h1>One</h1>' '<H6>Six</H6>' '<a href="https://a.org">A</a><a href="https://b.org">B</a>' '<area href="https://not.org">' '<a data-href="https://bad.org">A</a>' '<h2>Multi' 'line</h2>' >L1.html
for n in 1 2 3 4; do if [ -x /tmp/task$n ]; then /tmp/task$n && echo SYNTHETIC_$n=PASS; fi; done
cat every_third_line.txt urls.txt headings_utf8.txt
printf 'Привет Ёё\n' >headings_utf8.txt
/tmp/task5 && iconv -f CP866 -t UTF-8 headings_cp866.txt
/tmp/task6 && iconv -f CP1251 -t UTF-8 headings_cp1251.txt && iconv -f KOI8-R -t UTF-8 headings_koi8r.txt
cd ../hw-25.11
for n in part1 part2 test; do ghc -outputdir /tmp/b$n -o /tmp/$n $n.hs && /tmp/$n; done
ghc -e 'print (all ((== p1) . fromKV . unlines) (Data.List.permutations (lines (toKV p1))))' Person.hs
echo CHECKS_DONE