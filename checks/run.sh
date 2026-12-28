set -eu
mkdir -m 700 /work/pfx /tmp/userhome
export HOME=/tmp/userhome WINEPREFIX=/work/pfx WINEDEBUG=-all WINEDLLOVERRIDES='mscoree,mshtml='
W=/usr/lib/wine/wine64
/usr/lib/wine/wineserver64 -p200 || true
WINEDEBUG=fixme-all $W cmd /c ver || { df -h /work; exit 2; }
make -s -j2 all test.exe CXX='x86_64-w64-mingw32-g++-posix -static' CXXFLAGS='-std=c++20 -O0' > build.log 2>&1 || { tail -30 build.log; exit 1; }
$W test.exe > out 2>&1 || tail -20 out
tail -6 out
cat > Cases.fun <<'END'
function fact(n:int) returns r:int { if (n==0) r=1; else r=n*fact(n-1); }
function sum(n:int) returns r:int uses i:int { i=0; r=0; while(i<n) {r=r+i; i=i+1;} }
function grow() returns a:int[] {a[0]=42; a[3]=17;}
function copy(a:int[]) returns b:int[] {b=a; b[0]=8;}
function triple(x:int) returns a:int,b:int,c:int {a=x; b=x+1; c=x+2;}
function unpack(x:int) returns r:int uses a:int,b:int,c:int {a,b,c=triple(x); r=a*100+b*10+c;}
function safe(x:int) returns r:int {if(x!=0 and 12/x>1) r=1; else r=0;}
function divz(x:int) returns r:int {r=(10/x)*0;}
function outside(a:int[]) returns r:int {r=a[7]*0;}
function sub(x:int) returns r:int {r=2-5;}
function neg(x:int) returns r:int {r=-1;}
function clobber(x:int) returns r:int uses a:int,b:int,c:int {a=4; a,b,c=triple(x); r=a+1;}
function expr(x:int) returns r:int {r=(x+1)*(x+1)+(4*5);}
function branch(a:int,b:int,c:int,d:int) returns r:int {if(a<b and c+1<d) r=1; else r=0;}
END
cat > Mat.fun <<'END'
function read(a:int[][]) returns r:int {r=a[0][1];}
function write(a:int[][]) returns r:int[][] {r=a; r[0][1]=9;}
END
cat > Core.fun <<'END'
function fact(n:int) returns r:int { if (n==0) r=1; else r=n*fact(n-1); }
function sum(n:int) returns r:int uses i:int { i=0; r=0; while(i<n) {r=r+i; i=i+1;} }
function grow() returns a:int[] {a[0]=42; a[3]=17;}
function copy(a:int[]) returns b:int[] {b=a; b[0]=8;}
function triple(x:int) returns a:int,b:int,c:int {a=x; b=x+1; c=x+2;}
function unpack(x:int) returns r:int uses a:int,b:int,c:int {a,b,c=triple(x); r=a*100+b*10+c;}
END
cat > Minus.fun <<'END'
function sub(x:int) returns r:int {r=2-5;}
function neg(x:int) returns r:int {r=-1;}
END
cat > Dead.fun <<'END'
function divz(x:int) returns r:int {r=(10/x)*0;}
function outside(a:int[]) returns r:int {r=a[7]*0;}
END
cat > Nested.fun <<'END'
function make(x:int) returns a:int[] {a[0]=x;}
function use(x:int) returns r:int uses a:int[] {a=make(x); r=a[0];}
END
cat > Neg.fun <<'END'
function negative(x:int) returns r:int {r=-1;}
function clobber(x:int) returns r:int uses a:int,b:int,c:int {a=4; a,b,c=triple(x); r=a+1;}
function triple(x:int) returns a:int,b:int,c:int {a=x; b=x+1; c=x+2;}
END
cat > Probe.java <<'END'
import java.lang.reflect.*;
class Probe {
 static ImmutableIntArray arr=ImmutableIntArray.of(3,6);
 static String val(Object v) throws Exception {
  if(v instanceof Integer)return v.toString();
  if(v instanceof ImmutableIntArray a){String s="[";for(int i=0;i<a.length();i++)s+=(i==0?"":",")+a.get(i);return s+"]";}
  String s="";for(Field f:v.getClass().getFields())s+=f.getName()+"="+val(f.get(v))+" ";return s;
 }
 static void run(String c,String m,Object... a){try{
  for(Method x:Class.forName(c).getDeclaredMethods())if(x.getName().equals(m)){System.out.println(m+" -> "+val(x.invoke(null,a)));return;}
  System.out.println("missing "+m);
 } catch(Throwable e){Throwable t=e.getCause()==null?e:e.getCause();String s=t.toString();System.out.println(m+" -> "+s.substring(0,Math.min(190,s.length())));}}
 public static void main(String[] args)throws Exception{
 run("epi","reverseAndSum",arr); run("epi","buildAndTest");
 for(String s:"fact sum triple unpack sub neg clobber expr".split(" "))run("Cases",s,5);
 run("Cases","grow");run("Cases","copy",arr);System.out.println("original "+val(arr));run("Cases","branch",1,2,3,7);
 run("Cases","safe",0);run("Cases","divz",0);run("Cases","outside",arr);
 run("Mat","read", (Object)new ImmutableIntArray[]{arr});run("Mat","write",(Object)new ImmutableIntArray[]{arr});
 run("Nested","use",8);run("Neg","negative",5);run("Neg","clobber",5);run("Core","fact",5);run("Core","copy",arr);run("Core","triple",5);run("Core","sum",5);run("Core","grow");run("Core","unpack",5);
 run("Minus","sub",5);run("Minus","neg",5);
 run("Dead","divz",0);run("Dead","outside",arr);
 }} 
END
javac -cp /runtime.jar Probe.java
for d in plain opt; do
 mkdir -p "$d"
 flag=""; if [ "$d" = opt ];then flag=-opt;fi
 for s in tests/epi.fun Cases.fun Mat.fun Core.fun Minus.fun Dead.fun Nested.fun Neg.fun; do
  echo ">>> $d $s"
  $W compiler.exe "$s" -path="$d" -log $flag || echo "failed $?"
 done
 ls -l "$d"; test -s "$d/epi.class"
 javac -cp "$d:/runtime.jar" -d "$d" tests/Driver.java && java -Xverify:all -cp "$d:/runtime.jar" Driver || true
 timeout 12 java -Xverify:all -cp "$d:.:/runtime.jar" Probe || true
 javap -c -cp "$d" Minus Dead Neg || true
done
