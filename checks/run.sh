set -eu
cd HaskellHW
ghc --version
for n in 1 2 3 4 5; do
ghc -O0 -o /tmp/task$n Task$n.hs
/tmp/task$n
done
python3 -V 2>/dev/null || true
# Extra fixture, in the disposable working directory only.
printf '<h1>One</h1>\n<H6>Two</H6>\n<h3>Three\nFour</h3>\n<a href="https://example.org/a">A</a>\n<a href="https://example.org/b?q=1">B</a>\n' > L1.html
/tmp/task1
/tmp/task2
/tmp/task3
/tmp/task4
/tmp/task5
cat result2.txt result3.txt result4.txt
printf 'One\nTwo\nThree Four\n' >/tmp/expected
diff -u /tmp/expected result4.txt || true
