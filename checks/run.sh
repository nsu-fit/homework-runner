set -u
python --version
rc=0
for t in HW2 HW3 HW4; do
 echo "=== $t ==="; python -m unittest discover -s "$t/tests" -v || rc=1
done
python - <<'PY'
from HW3.semantic import analyze
ast, errors = analyze("f() returns r:int uses a { r=length(a); a[0]=1; }")
print("Known inference case",errors)
from HW4.ir import lower
from HW4.optimize import optimize
from HW4.runtime import execute
ast, errors = analyze("f(x:int) returns r:int { r=x+0; }")
assert not errors, errors
before=lower(ast)
after=optimize(before,passes=("const","algebra","dce"))
for x in [0,-1,2147483647,-2147483648]:
 assert execute(before,"f",[x]) == execute(after,"f",[x]) == (x,)
print("Independent IR checks passed")
PY
if [ "$?" -ne 0 ]; then rc=1; fi
exit "$rc"
