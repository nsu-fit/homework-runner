set -eu
python3 --version
java -version
base64 -d /checks/runtime.b64 >/tmp/course.jar
sha256sum /tmp/course.jar runtime/funny-runtime.jar
cmp -s /tmp/course.jar runtime/funny-runtime.jar && echo CANONICAL_RUNTIME_MATCH || echo CANONICAL_RUNTIME_DIFFERS
cat >/tmp/independent.funny <<'EOF'
triple(a:int) returns x:int,y:int,z:int {x=a;y=a+1;z=a+2;}
tuples() returns r:int uses a:int,b:int,c:int {a,b,c=triple(3);r=a*100+b*10+c;}
arraycopy() returns r:int uses a:int[],b:int[] {a[0]=42;b=a;b[3]=17;r=length(a)*100+length(b)*10+b[3]+b[1];}
collision() returns r:int uses t0:int {t0=7;r=1+2;r=r+t0;}
broken() returns r:int {assert false;r=1;}
hypothesis() returns r:int {assume false;r=2;}
EOF
python3 funny_main.py /tmp/independent.funny --run tuples
python3 funny_main.py /tmp/independent.funny --run arraycopy
python3 funny_main.py /tmp/independent.funny --run collision
python3 funny_main.py /tmp/independent.funny --run broken
python3 funny_main.py /tmp/independent.funny --run hypothesis
for func in broken hypothesis; do
 if python3 funny_main.py /tmp/independent.funny --run "$func" --runtime-asserts >/tmp/runtime.log 2>&1; then echo "$func incorrectly accepted"; else grep -E 'AssertionError' /tmp/runtime.log || cat /tmp/runtime.log; fi
done
python3 tfinal/model/check.py NuSMV
