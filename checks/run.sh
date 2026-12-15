set -eu
ghc --version
cd hw-18.11
mkdir -p /tmp/check /tmp/original
for n in 1 2 3 4 5 6; do ghc -v0 -outputdir /tmp/b$n -o /tmp/task$n task$n.hs; done
cp L1.html /tmp/original/
(cd /tmp/original
 /tmp/task1 >count.txt
 tr -cd '<' <L1.html | wc -c >expected_count
 diff -u expected_count count.txt && echo ORIGINAL_COUNT_PASS
 /tmp/task2
 sed -n '3~3p' L1.html >expected_lines
 diff -u expected_lines every_third_line.txt && echo ORIGINAL_THIRD_PASS
)
ghc -v0 -e 'Main.check "everyThird" "c\nf\n" (TextTasks.everyThird "a\nb\nc\nd\ne\nf\ng\n")' test.hs
cd /tmp/check
printf '<h1>Ёж</h1>\n<H2>Привет</H2>\n<h3>Третий</h3>\n' >L1.html
printf 'Ёж\nПривет\nТретий\n' >expected
/tmp/task4
diff -u expected headings_utf8.txt && echo SIMPLE_HEADINGS_PASS
/tmp/task5
iconv -f UTF-8 -t CP866 expected >exp866
cmp exp866 headings_cp866.txt && echo ENCODING_866_PASS
/tmp/task6
iconv -f UTF-8 -t KOI8-R expected >expkoi
cmp expkoi headings_koi8r.txt && echo ENCODING_KOI_PASS
test -f headings_cp1251.txt || echo MISSING_CP1251
printf '<h1>First</h1>\n<h2>Two\nwords</h2>\n<h3>Last</h3>\n' >L1.html
/tmp/task4
printf 'First\nTwo words\nLast\n' >expected
diff -u expected headings_utf8.txt || echo MULTILINE_HEADING_FAIL
