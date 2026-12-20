set -eu
python3 - <<'PY'
from hw3.src.semantic import compile_source
from hw2.src.parser import parse
from hw4.src.ir import generate
from hw4.src.optimize import optimize
from hw4.src.runtime import execute
from t1.src.compiler import compile_file, DEFAULT_JAR
from pathlib import Path
import tempfile, subprocess, os
positive = [
'f() returns r:int uses x:int {x=1;r=x;}',
'f(a:int[]) returns r:int uses b {b=a;b[3]=9;r=length(b);}',
'g() returns a:int,b:int,c:int {a=2;b=3;c=4;} f() returns r:int uses x,y,z {x,y,z=g();r=x+10*y+100*z;}'
]
for i,s in enumerate(positive):
    ast,errors=compile_source(s)
    print('positive',i,errors)
    assert not errors
negative=[
'f(a:int) returns r:int {a=1;r=a;}',
'f() requires r==0 returns r:int {r=0;}',
'f() returns r:int uses x {r=0;}',
'f() returns r:int {r=length(1);}'
]
for i,s in enumerate(negative):
    errors=compile_source(s)[1]
    assert errors
    print('negative',i,errors)
s='g(a:int) returns r:int {r=a;} f(a:int[]) returns r:int uses x {x=g(a);x=a;r=0;}'
ast,errors=compile_source(s)
print('inference after erroneous call',errors)
s='g() returns a:int,b:int,c:int {a=2;b=3;c=4;} f() returns r:int uses x,y,z {x,y,z=g();r=x+10*y+100*z;} copy(a:int[]) returns b:int[] {b=a;b[3]=17;} over(a:int) returns r:int {r=a+1;} collide() returns r:int uses t0:int {t0=7;r=1+2;r=r+t0;}'
ast,errors=compile_source(s)
print('IR errors',errors)
assert not errors
p=generate(ast,False)
for v in [p,{n:optimize(f) for n,f in p.items()}]:
    for n,args,expected in [('f',[],432),('copy',[[42]],[42,0,0,17]),('over',[2147483647],-2147483648),('collide',[],10)]:
        got=execute(v,n,args)
        print('IR',n,got,expected)
        assert got==expected
with tempfile.TemporaryDirectory() as d:
    p=Path(d)/'check.funny'
    p.write_text(s)
    for no_opt in (False,True):
        out=Path(d)/str(no_opt)
        compile_file(p,out,no_opt=no_opt)
        cp=os.pathsep.join([str(out),str(DEFAULT_JAR)])
        harness=out/'Independent.java'
        harness.write_text('public class Independent {public static void main(String[] args) {int[] t=FunnyModule.g();if(!java.util.Arrays.equals(t,new int[]{2,3,4}) || FunnyModule.f()!=432 || FunnyModule.over(2147483647)!=-2147483648 || FunnyModule.collide()!=10) throw new AssertionError();ImmutableIntArray a=ImmutableIntArray.of(42),b=FunnyModule.copy(a);if(a.length()!=1 || b.length()!=4 || b.get(1)!=0 || b.get(3)!=17) throw new AssertionError();System.out.println("JVM independent OK");}}')
        subprocess.run(['javac','-cp',cp,str(harness)],check=True)
        subprocess.run(['java','-Xverify:all','-cp',cp,'Independent'],check=True)
PY
