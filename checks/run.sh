set -eu
ghc --version
for n in 1 2; do (cd task$n; bash test.sh); done
for n in 3 4 5; do (cd task$n; ghc -outputdir /tmp/b$n -o /tmp/task$n Main.hs); done
(cd task5; ghc -outputdir /tmp/b5r -o /tmp/read5 Read.hs)
/tmp/task3 /tmp/person
/tmp/task4 /tmp/person | grep -Fx 'p2 == p1'
/tmp/task5 /tmp/kv
cat /tmp/kv
/tmp/read5 /tmp/kv | grep -Fx 'p2 == p1'
printf 'weight = 20.5\nname = "Winnie the Pooh"\nage = 7\n' >/tmp/kv
/tmp/read5 /tmp/kv | grep -Fx 'p2 == p1'
printf 'name = "A = B"\nage = 42\nweight = -0.5\n' >/tmp/kv
/tmp/read5 /tmp/kv | grep -F 'Person {name = "A = B", age = 42, weight = -0.5}'
printf 'name = "A"\nage = 42\n' >/tmp/kv
if /tmp/read5 /tmp/kv; then exit 1; fi
echo INDEPENDENT_PASS