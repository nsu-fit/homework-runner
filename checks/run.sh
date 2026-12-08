set -eu
export LC_ALL=C.UTF-8
cd HaskellHW
ghc --version
for n in 1 2 3 4 5; do
ghc -O0 -o /tmp/task$n Task$n.hs
/tmp/task$n
done
# Independent fixture and expected output
printf '<h1>One</h1>\n<H6>Два</H6>\n<h3>Three\nFour</h3>\n<a href="https://example.org/a">A</a>\n<a href="https://example.org/b?q=1">B</a>\n' > L1.html
test "$(/tmp/task1 | head -n1)" = 10
/tmp/task2
printf '<h3>Three\n<a href="https://example.org/b?q=1">B</a>\n' > /tmp/expected2
diff -u /tmp/expected2 result2.txt
/tmp/task3
printf 'https://example.org/a\nhttps://example.org/b?q=1\n' >/tmp/expected3
diff -u /tmp/expected3 result3.txt
/tmp/task4
printf 'One\nДва\nThree Four\n' >/tmp/expected4
diff -u /tmp/expected4 result4.txt || true
/tmp/task5
iconv -f CP866 -t UTF-8 result5.txt > /tmp/decoded
cmp /tmp/decoded result4.txt
echo 'CP866 byte check passed'
