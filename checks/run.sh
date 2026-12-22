set -eu
export LC_ALL=C.UTF-8
ghc --version
cd III
for n in 1 2 3 4 5 6; do ghc -fforce-recomp "$n.hs" -o "/tmp/t$n"; done
for n in 1 2 3 4 5 6; do echo "ORIGINAL $n"; /tmp/t$n; done
printf '%s\n' '<a href="https://ok/1"><area href="https://bad"><a href="http://bad">' '<A HREF="https://ok/2"><a class="x" href="https://ok/3">' '<H3>Ёж' 'сова</H3><h6>last</h6>' > L1.html
/tmp/t3; /tmp/t4
echo URLS; cat urls.txt
echo HEADINGS; cat headings.txt
printf 'Ёж сова\nlast\n' >headings.txt
/tmp/t5; /tmp/t6
for pair in CP866:headings866.txt CP1251:headings1251.txt KOI8-R:headingskoi8r.txt; do iconv -f UTF-8 -t "${pair%:*}" headings.txt >/tmp/expected; cmp /tmp/expected "${pair#*:}"; done
echo 'Encoding checks passed'
cd ../IV
for n in 3 4 5-read 5-write; do ghc -fforce-recomp -i. "$n.hs" -o "/tmp/s$n"; done
/tmp/s3; /tmp/s4; /tmp/s5-write; /tmp/s5-read
printf '%s\n' 'weight = 42.5' 'name = "Ёж  сова"' 'age = 23' >person2.txt
/tmp/s5-read
echo 'Serialization execution completed'
