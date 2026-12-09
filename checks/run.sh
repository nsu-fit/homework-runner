set -eu
ghc --version
for name in WritePart1 ReadPart1 WritePart2 ReadPart2; do
  mkdir -p "/tmp/build-$name"
  ghc -outputdir "/tmp/build-$name" -o "/tmp/$name" "$name.hs"
done
/tmp/WritePart1
/tmp/ReadPart1 > /tmp/part1
cat /tmp/part1
grep -Fx True /tmp/part1
ghc -e testPart1 ReadPart1.hs
/tmp/WritePart2
cat person-fields.txt
/tmp/ReadPart2
ghc -e testPart2 ReadPart2.hs
python3 -c 'import itertools' 2>/dev/null || true
# Exercise every permutation without relying on Python in the image.
ghc -e 'let ls = lines "name = \"Winnie the Pooh\"\nage = 7\nweight = 20.5\n" in print (all ((== Just p1) . parsePerson . unlines) (Data.List.permutations ls))' ReadPart2.hs > /tmp/perms
cat /tmp/perms
grep -Fx True /tmp/perms
ghc -e 'print (parsePerson "weight = -0.5\nname = \"A = B\"\nage = 42\n" == Just (Person "A = B" 42 (-0.5)))' ReadPart2.hs > /tmp/other
cat /tmp/other
grep -Fx True /tmp/other
ghc -e 'print (all ((== Nothing) . parsePerson) ["name = \"x\"\nage = 2\n", "name = \"x\"\nage = no\nweight = 2.0\n", "name = \"x\"\nage = 2\nage = 3\n"])' ReadPart2.hs > /tmp/invalid
cat /tmp/invalid
grep -Fx True /tmp/invalid
echo "Independent serialization checks passed"
