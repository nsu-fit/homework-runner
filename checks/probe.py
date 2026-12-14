import json, os, pathlib, re, subprocess, sys
root = pathlib.Path.cwd()
out = root / "_independent"
out.mkdir(exist_ok=True)
jar = pathlib.Path("/checks/course-runtime.b64")
import base64
runtime = out / "funny-runtime.jar"
runtime.write_bytes(base64.b64decode(jar.read_text()))
source = r"""
arithmetic(a:int, b:int) returns r:int { r=(a+7)*(b-3)-a/3; }
flow(n:int) returns r:int uses i:int {
 r=0; i=0;
 while(i<n) { if(i/2*2==i) r=r+i; else r=r-1; i=i+1; }
}
pair(a:int,b:int) returns x:int,y:int { x=b; y=a; }
triple(a:int,b:int,c:int) returns x:int,y:int,z:int { x=c; y=a; z=b; }
unpack() returns r:int uses a:int,b:int,c:int {
 a,b,c=triple(2,3,7); r=a*100+b*10+c;
 a,b=pair(a,b); r=r+a*10+b;
}
empty() returns a:int[] {}
grow() returns a:int[] { a[0]=42; a[3]=17; }
copy(a:int[]) returns original:int[],changed:int[] {
 original=a; changed=original; changed[1]=99; changed[4]=8;
}
getcopy(a:int[]) returns old:int, fresh:int, n:int uses o:int[],c:int[] {
 o,c=copy(a); old=o[1]; fresh=c[1]; n=length(c);
}
mixed(a:int[]) returns x:int[],n:int,y:int[] {
 x=a; x[2]=8; n=length(a); y=a;
}
unpackmixed(a:int[]) returns l:int, m:int, v:int uses x:int[],y:int[] {
 x,m,y=mixed(a); l=length(x); v=y[0];
}
inferred() returns a:int[] uses b {
 if(false) b[3]=1;
 a=b;
}
again() returns r:int uses a:int[] {
 a[5]=77; a=empty(); r=length(a);
}
fact(n:int) returns r:int {
 if(n<=1) r=1; else r=n*fact(n-1);
}
even(n:int) returns r:int { if(n==0) r=1; else r=odd(n-1); }
odd(n:int) returns r:int { if(n==0) r=0; else r=even(n-1); }
short(n:int) returns r:int {
 r=0;
 if(n!=0 and 1/n==0) r=1;
 if(n==0 or 1/n>0) r=r+2;
 if(n!=0 -> 1/n==0) r=r+4;
}
overflow(n:int) returns a:int,b:int,c:int {
 a=2147483647+1; b=n+1; c=-2147483648/-1;
}
sumseven(a:int,b:int,c:int,d:int,e:int,f:int,g:int) returns r:int {
 r=a+b+c+d+e+f+g;
}
nested(n:int) returns r:int { r=sumseven(n,n+1,n+2,n+3,n+4,n+5,n+6); }
quot(a:int,b:int) returns r:int { r=a/b; }
divtrap(n:int) returns r:int uses t:int { t=10/n; r=0; }
readtrap(a:int[],i:int) returns r:int uses t:int { t=a[i]; r=0; }
writetrap(i:int) returns r:int uses a:int[] { a[i]=4; r=0; }
annot(n:int)
requires n>100
returns r:int
ensures r<0
{ assert n==1; assume false; r=n+1; }
"""
harness = r"""
import java.lang.reflect.*;
import java.util.*;
public class ProbeHarness {
 static Class<?> cls;
 static int count=0;
 static Object call(String name, Object... args) throws Throwable {
   for(Method m: cls.getDeclaredMethods()) if(m.getName().equals(name)) {
     try { return m.invoke(null,args); }
     catch(InvocationTargetException e) { throw e.getCause(); }
   }
   throw new AssertionError("method missing "+name);
 }
 static Object normalized(Object x) {
   if(x instanceof ImmutableIntArray) {
     ImmutableIntArray a=(ImmutableIntArray)x;
     int[] v=new int[a.length()];
     for(int i=0;i<v.length;i++) v[i]=a.get(i);
     return v;
   }
   return x;
 }
 static void eq(String name,Object expected,Object... args) throws Throwable {
   Object actual=normalized(call(name,args));
   if(!Objects.deepEquals(expected,actual))
     throw new AssertionError(name+" expected="+Arrays.deepToString(new Object[]{expected})+" actual="+Arrays.deepToString(new Object[]{actual}));
   count++;
 }
 static void trap(String name,Class<?> expected,Object... args) throws Throwable {
   Throwable err=null;
   try {call(name,args);}catch(Throwable e){err=e;}
   if(err==null || !expected.isInstance(err))throw new AssertionError(name+" expected "+expected+" got "+err);
   count++;
 }
 public static void main(String[] args) throws Throwable {
   cls=Class.forName(args[0]);
   if(!Modifier.isPublic(cls.getModifiers()) || !Modifier.isFinal(cls.getModifiers()))throw new AssertionError("class modifiers");
   for(Method m:cls.getDeclaredMethods())if(!Modifier.isPublic(m.getModifiers())||!Modifier.isStatic(m.getModifiers()))throw new AssertionError("method modifiers");
   if(cls.getDeclaredMethod("triple",int.class,int.class,int.class).getReturnType()!=int[].class)throw new AssertionError("tuple ABI");
   if(cls.getDeclaredMethod("grow").getReturnType()!=ImmutableIntArray.class)throw new AssertionError("array ABI");
   count++;
   eq("arithmetic",27,2,6);
   eq("arithmetic",-18,-10,10);
   eq("flow",16,9);
   eq("flow",0,0);
   eq("unpack",750);
   eq("pair",new int[]{8,4},4,8);
   eq("triple",new int[]{7,2,3},2,3,7);
   eq("empty",new int[]{});
   eq("grow",new int[]{42,0,0,17});
   ImmutableIntArray a=ImmutableIntArray.of(3,5);
   eq("getcopy",new int[]{5,99,5},a);
   if(a.length()!=2||a.get(0)!=3||a.get(1)!=5)throw new AssertionError("input mutated");
   count++;
   eq("unpackmixed",new int[]{3,2,3},a);
   eq("inferred",new int[]{});
   eq("again",0);
   eq("fact",1,0);
   eq("fact",720,6);
   eq("even",1,10);
   eq("odd",1,9);
   eq("short",6,0);
   eq("short",5,2);
   eq("overflow",new int[]{-2147483648,-2147483648,-2147483648},2147483647);
   eq("nested",42,3);
   eq("quot",-3,-7,2);
   eq("quot",-3,7,-2);
   eq("annot",4,3);
   trap("divtrap",ArithmeticException.class,0);
   trap("readtrap",ArrayIndexOutOfBoundsException.class,a,-1);
   trap("readtrap",ArrayIndexOutOfBoundsException.class,a,2);
   trap("writetrap",ArrayIndexOutOfBoundsException.class,-1);
   System.out.println("INDEPENDENT "+args[0]+": "+count+" checks passed");
 }
}
"""
(out / "ProbeHarness.java").write_text(harness)
for mode in ("plain","optimized"):
    d=out/mode
    command=[sys.executable,"main.py","--stdin","--jvm","--class-name","Probe","--out-dir",str(d),"--runtime-jar",str(runtime)]
    if mode=="plain": command.append("--no-opt")
    p=subprocess.run(command,input=source,text=True,capture_output=True,timeout=45)
    if p.returncode: print(p.stdout,p.stderr);raise SystemExit("independent compilation failed")
    cp=os.pathsep.join([str(runtime),str(d)])
    subprocess.run(["javac","-cp",cp,"-d",str(d),str(out/"ProbeHarness.java")],check=True,timeout=30)
    subprocess.run(["java","-Xverify:all","-cp",cp,"ProbeHarness","Probe"],check=True,timeout=30)
bad = [
 ("bad(n:int) returns r:int { n=2; r=n; }","read-only parameter"),
 ("bad(a:int[]) returns r:int { a[0]=4; r=0; }","read-only parameter"),
 ("bad(a:int[]) returns r:int { r=a+1; }","must have type int"),
 ("bad() returns r:int { r=unknown; }","Unknown variable"),
 ("f(x:int) returns r:int {r=x;} bad() returns r:int {r=f();}","expects 1 argument"),
 ("f() returns r:int {r=1;} bad() returns a:int,b:int {a,b=f();}","tuple assignment"),
 ("bad() returns r:int {r=1}","Parse error"),
]
for i,(src,expected) in enumerate(bad):
    d=out/f"negative{i}"
    p=subprocess.run([sys.executable,"main.py","--stdin","--jvm","--out-dir",str(d)],
                     input=src,text=True,capture_output=True,timeout=30)
    assert p.returncode!=0 and expected in p.stderr,(i,p.returncode,p.stdout,p.stderr)
    assert not list(d.glob("*.class")),(i,"class created after error")
print("INDEPENDENT semantic negatives: 7 passed")
p=subprocess.run([sys.executable,"main.py","--stdin","--run","grow","--class-name","CliProbe",
                  "--out-dir",str(out/"cli"),"--runtime-jar",str(runtime)],input=source,text=True,capture_output=True,timeout=30)
assert p.returncode==0 and json.loads(p.stdout)==[42,0,0,17],(p.returncode,p.stdout,p.stderr)
print("INDEPENDENT CLI: 1 passed")
