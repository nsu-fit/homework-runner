set -eu
export LC_ALL=C.UTF-8
ghc --version
ghci -v0 dz_21_10.hs -e 'print (f21 [] == 0 && f21 [0,2,0] == 1 && f21 [0,1,2] == 3)'
cd /work/person
ghc -v0 -fforce-recomp task34.hs -o /tmp/p34
/tmp/p34
ghc -v0 -fforce-recomp task5.hs -o /tmp/p5
/tmp/p5
ghci -v0 Person.hs -e 'print (all (\rows -> (read (getValue "name" rows)::String) == "Two  spaces" && (read (getValue "age" rows)::Int) == 7 && (read (getValue "weight" rows)::Double) == 20.5) (Data.List.permutations ["name = \"Two  spaces\"","age = 7","weight = 20.5"]))'
cd /work/Text
for i in 1 2 3 4 5; do ghc -v0 -fforce-recomp Task$i.hs -o task$i; done
ghc -v0 -fforce-recomp Tests.hs -o tests
./tests
./task1; ./task2; ./task3; ./task4; ./task5
iconv -f UTF-8 -t CP866 headings.txt >/tmp/cp866
cmp /tmp/cp866 headings_cp866.txt
printf 'Original output lengths: '; wc -l third_lines.txt urls.txt headings.txt
mkdir /tmp/synth; cd /tmp/synth
printf '<h1>One\n two</h1>\n<a href="https://example.org/путь">link</a>\n<h2>Привет</h2>\n<h3>Bad</h4>\n' >L1.html
/work/Text/task3; /work/Text/task4; /work/Text/task5
printf 'https://example.org/путь\n' >/tmp/expected-url
printf 'One two\nПривет\n' >/tmp/expected-heading
cmp urls.txt /tmp/expected-url
cmp headings.txt /tmp/expected-heading
iconv -f UTF-8 -t CP866 headings.txt >/tmp/cp866
cmp headings_cp866.txt /tmp/cp866
echo INDEPENDENT_OK
