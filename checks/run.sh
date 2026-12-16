set -eu
export LC_ALL=C.UTF-8
ghc --version
for i in WritePart1 ReadPart1 WritePart2 ReadPart2; do ghc -v0 -fforce-recomp "$i.hs" -o "/tmp/$i"; /tmp/$i; done
ghci -v0 ReadPart2.hs -e 'print (all (\xs -> parsePerson (unlines xs) == Person "Two  spaces" 7 20.5) (permutations ["name = \"Two  spaces\"","age = 7","weight = 20.5"]))'
ghci -v0 Person.hs -e 'print ((read (show (Person "Two  spaces" 7 20.5))::Person) == Person "Two  spaces" 7 20.5)'
