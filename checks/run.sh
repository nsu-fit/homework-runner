set -eu
ghc --version
ghc -e 'print (f21 [], f21 [1,2,3], f21 [0,1,3], f24 [1], f24 [1,1,2], f24 [3,3,4,2,4,4,2,4,4], f24 [1,2,3])' dz_21_10.hs
ghc -e task34 person.hs
ghc -e task5 person.hs
cat person2.txt
ghc -e 'print (let rows = ["weight = 20.5","age = 7","name = \"A = B\""] in Person (read (getValue "name" rows)) (read (getValue "age" rows)) (read (getValue "weight" rows)))' person.hs
if ghc -o /tmp/person person.hs; then echo MAIN_PRESENT; else echo NO_MAIN; fi