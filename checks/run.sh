set -eu
java -version
mkdir -p out/project
javac -encoding UTF-8 -d out/project src/*.java tests/*.java
for t in AstTypesTest SemanticAnalyzerTest IrTest IrFormulaTest ProjectTest; do java -Xverify:all -cp out/project "$t"; done
cat >/tmp/Grow.funny <<'EOF'
grow() returns r:int[] { r[0] = 42; r[3] = 17; }
EOF
set +e
java -Xverify:all -cp out/project Main /tmp/Grow.funny -d /tmp/out --run grow
echo "grow_exit=$?"
