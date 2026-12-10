set -eu
java -version
mkdir -p /tmp/classes target
find src/main/java src/test/java -name '*.java' >/tmp/sources
javac -encoding UTF-8 -cp '/usr/share/java/*' -d /tmp/classes @/tmp/sources
java -jar /usr/share/java/junit-platform-console-standalone.jar --class-path "/tmp/classes:/usr/share/java/asm.jar" --scan-class-path --details summary || echo AUTHOR_TEST_FAILURE
cat >/tmp/Probe.java <<'EOF'
import Compiler.FunnyCompiler;
import JVM.JVMGenerator;
import java.lang.reflect.*;
import java.util.*;
public class Probe {
 static class Loader extends ClassLoader { Class<?> make(String n, byte[] b){return defineClass(n,b,0,b.length);} }
 static String run(String name, byte[] b, Class<?>[] ts,Object[] args){
  try { Object v=new Loader().make(name,b).getMethod("main",ts).invoke(null,args);
   return v instanceof Object[] a?Arrays.deepToString(a):v instanceof int[] a?Arrays.toString(a):String.valueOf(v);
  } catch(Throwable t){return (t instanceof InvocationTargetException?t.getCause():t).getClass().getSimpleName();}
 }
 static void test(String id,String src,Class<?>[] ts,Object[] args,String expected){
  try{var c=new FunnyCompiler().compile(src);String after=run("FunnyProgram",c.jvmBytecode(),ts,args);
   String before=run("Before",new JVMGenerator("Before").generate(c.ast(),c.ir()),ts,args);
   System.out.println(id+" expected="+expected+" before="+before+" after="+after);
   if(id.equals("live"))System.out.println("graph="+c.conflictGraph()+" colors="+c.colors());
  }catch(Throwable t){System.out.println(id+" ERROR "+t);}
 }
 public static void main(String[] x){
  Class<?> I=int.class,A=int[].class;
  test("div","function main(z:int) returns r:int {r=1/z; r=7;}",new Class[]{I},new Object[]{0},"ArithmeticException");
  test("read","function main(a:int[]) returns r:int {r=a[1];r=7;}",new Class[]{A},new Object[]{new int[]{3}},"ArrayIndexOutOfBoundsException");
  test("label","function main(a:int) returns L1:int {L1=a+1;}",new Class[]{I},new Object[]{3},"4");
  test("imp","function main(a:int,b:int) returns r:int {if(a>0 -> b>0){r=1;}else{r=0;}}",new Class[]{I,I},new Object[]{1,-1},"0");
  test("live","function main(a:int,b:int) returns r:int {r=a+1;if(b>0){r=r+2;}else{r=r+3;}}",new Class[]{I,I},new Object[]{3,1},"6");
  test("zero","function zero() returns r:int {r=7;} function main() returns r:int {r=zero();}",new Class[]{},new Object[]{},"7");
  test("tuple","function pair(a:int) returns x:int,y:int {x=a;y=a+1;} function main(a:int) returns r:int,s:int {r,s=pair(a);}",new Class[]{I},new Object[]{4},"[4, 5]");
  test("grow","function main() returns a:int[] {a[0]=42;a[3]=17;}",new Class[]{},new Object[]{},"[42, 0, 0, 17]");
  test("uses","function main(a:int) returns r:int uses x:int {x=a+1;r=x;}",new Class[]{I},new Object[]{3},"4");
  test("assert","function main() returns r:int {assert true;r=7;}",new Class[]{},new Object[]{},"7");
 }
}
EOF
javac -cp '/tmp/classes:/usr/share/java/*' -d /tmp/classes /tmp/Probe.java
java -cp '/tmp/classes:/usr/share/java/*' Probe
# Compile each submitted example, compare before/after via reflection using submitted invocations where feasible
for f in shell_code_test/tests/*.funny; do
 echo "EXAMPLE $(basename "$f")"
 java -cp '/tmp/classes:/usr/share/java/*' Main "$f" --show=none || echo COMPILE_FAILED
done
