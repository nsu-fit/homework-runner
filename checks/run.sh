set -eu
python --version
java -version
python -m unittest discover -s HW2/tests -v
python -m unittest discover -s HW3/tests -v
python -m unittest discover -s HW4/tests -v
python -m unittest discover -s project/tests -v
python - <<'PY'
import subprocess,json,pathlib
p=pathlib.Path('Independent.funny')
p.write_text('''
triple(n:int) returns a:int,b:int,c:int { a=n; b=n+1; c=n+2; }
main() returns r:int uses t0:int,a:int,b:int,c:int {
 t0=7; a,b,c=triple(3); r=t0+a+b+c;
}
grow() returns r:int[] uses a:int[] { a[4]=13; r=a; a[4]=21; }
checked(x:int) returns r:int { assume x>=0; assert x!=0; r=x; }
skip(x:int) returns r:int { assert 10/x>0; r=7; }
''',encoding='utf-8')
def test(method,args,expected,flags=(),err=None):
 r=subprocess.run(['python','-m','project',str(p),*flags,'--run',method,*args],capture_output=True,text=True,timeout=30)
 if err: assert r.returncode!=0 and err in r.stderr,(method,r.stdout,r.stderr)
 else: assert r.returncode==0 and json.loads(r.stdout)==expected,(method,r.stdout,r.stderr)
 print('INDEPENDENT PASS',method,flags,err)
for f in [(),('--no-opt',)]:
 test('main',[],19,f)
 test('triple',['3'],[3,4,5],f)
 test('grow',[],[0,0,0,0,13],f)
test('checked',['0'],0)
test('checked',['0'],None,('--runtime-asserts',),'AssertionError')
test('checked',['-1'],None,('--runtime-asserts',),'AssertionError')
test('skip',['0'],7)
test('skip',['0'],None,('--runtime-asserts',),'ArithmeticException')
PY
