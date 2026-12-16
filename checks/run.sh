set -eu
export LC_ALL=C.UTF-8
ghc --version
for i in 1 2 3 4 5; do ghc -v0 -fforce-recomp Task$i.hs -o task$i; done
for i in 1 2 3 4 5; do ./task$i; done
iconv -f UTF-8 -t CP866 result4.txt >/tmp/cp866
cmp result5.txt /tmp/cp866
wc -l result2.txt result3.txt result4.txt
mkdir /tmp/synth; cd /tmp/synth
printf '<h1>One\n two</h1>\n<a href="https://example.org/путь">link</a>\n<H2>Привет</H2>\n<h3>Bad</h4>\n' > L1.html
/work/task1; /work/task2; /work/task3; /work/task4; /work/task5
printf 'https://example.org/путь\n' >/tmp/expected-url
cmp result3.txt /tmp/expected-url
echo HEADING_OUTPUT
cat result4.txt
iconv -f UTF-8 -t CP866 result4.txt >/tmp/cp866
cmp result5.txt /tmp/cp866
echo INDEPENDENT_ENCODING_OK
