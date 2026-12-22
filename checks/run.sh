set -eu
cd hw-18.11
export LC_ALL=C.UTF-8
ghc --version
for f in task1 task2 task3 task4 task5 task6 test; do
  ghc -fforce-recomp -i. "$f.hs" -o "/tmp/$f"
done
/tmp/test
for f in task1 task2 task3 task4 task5 task6; do /tmp/$f; done
cp L1.html /tmp/original.html
printf '%s\n' '<area href="https://bad/a"><a data-href="https://bad/b"><a href="http://bad/c"><A HREF="https://ok/путь">' '<a class="x" href="https://ok/2">' '<h1>Ёж' 'сова</h1><H6>last</H6>' > L1.html
/tmp/task3; /tmp/task4; /tmp/task5; /tmp/task6
printf '%s\n' 'https://ok/путь' 'https://ok/2' >/tmp/expected
diff -u /tmp/expected urls.txt
printf '%s\n' 'Ёж сова' 'last' >/tmp/expected
diff -u /tmp/expected headings_utf8.txt
for pair in CP866:headings_cp866.txt CP1251:headings_cp1251.txt KOI8-R:headings_koi8r.txt; do iconv -f UTF-8 -t "${pair%:*}" /tmp/expected >/tmp/encoded; cmp /tmp/encoded "${pair#*:}"; done
echo 'independent CLI and byte checks passed'
