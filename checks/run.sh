set -eu
java -version
mkdir -p target /tmp/main /tmp/test
CP='.mvn/project/runtime/funny-runtime.jar:/opt/deps/*'
find src/main/java -name '*.java' >/tmp/mainfiles
javac -encoding UTF-8 -cp "$CP" -d /tmp/main @/tmp/mainfiles
find src/test/java -name '*.java' >/tmp/testfiles
javac -encoding UTF-8 -cp "/tmp/main:$CP" -d /tmp/test @/tmp/testfiles
java --enable-native-access=ALL-UNNAMED -cp "/tmp/main:/tmp/test:$CP" org.junit.platform.console.ConsoleLauncher execute --scan-class-path=/tmp/test --disable-banner
run() { java --enable-native-access=ALL-UNNAMED -cp "/tmp/main:$CP" Main "$@"; }
run shell_code_test/tests/tuple_three_ints.funny --run --args=982 > /tmp/tuple
grep -F '[9, 8, 2]' /tmp/tuple
run shell_code_test/tests/array_write_extend.funny --run >/tmp/array
grep -F '[42, 0, 0, 17]' /tmp/array
cat >/tmp/ind-copy.funny <<'EOF'
function main(a:int[]) returns b:int[] {
  b=a;
  b[3]=77;
}
EOF
run /tmp/ind-copy.funny --run '--args=[1,2]' >/tmp/copy
grep -F '[1, 2, 0, 77]' /tmp/copy
cat >/tmp/ind-overflow.funny <<'EOF'
function main(a:int) returns r:int {
  r=a+1;
}
EOF
run /tmp/ind-overflow.funny --run --args=2147483647 >/tmp/overflow
grep -F -- '-2147483648' /tmp/overflow
cat >/tmp/ind-bad.funny <<'EOF'
function main(a:int[]) returns r:int {
  r=a[100];
}
EOF
if run /tmp/ind-bad.funny --run '--args=[1,2]' >/tmp/bad 2>&1; then echo 'FAIL expected exception'; exit 1; fi
echo '5 CLI checks passed (tuple, arrays, overflow, exception)'
# Check required final ABI shape from generated class.
javap -classpath output/tuple_three_ints -public -s FunnyProgram
# Reproduce supplied translation validation pairs.
for name in add_zero multiply_one fold_constant incorrect; do
  set +e
  java --enable-native-access=ALL-UNNAMED -cp "/tmp/main:$CP" TV.TranslationValidationMain "tv_examples/${name}_before.ir" "tv_examples/${name}_after.ir" >/tmp/tv-${name}
  rc=$?
  set -e
  echo "TV $name exit $rc"
  if [ "$name" = incorrect ]; then test "$rc" = 1; grep -m1 SAT /tmp/tv-${name}; else test "$rc" = 0; grep -m1 UNSAT /tmp/tv-${name}; fi
done
