import Compiler.FunnyCompiler;
import JVM.JVMGenerator;
import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;

public class IndependentCheck {
  static int checks=0, failed=0;
  static class Loader extends ClassLoader {
    Class<?> load(byte[] b) { return defineClass(null,b,0,b.length); }
  }
  static Object[] copyArgs(Object[] args) {
    Object[] c=args.clone();
    for(int i=0;i<c.length;i++) if(c[i] instanceof int[] a)c[i]=a.clone();
    return c;
  }
  static String show(Object o) {
    return o instanceof int[] a ? Arrays.toString(a) : String.valueOf(o);
  }
  static Throwable root(Throwable t) {
    while(t instanceof InvocationTargetException && t.getCause()!=null)t=t.getCause();
    return t;
  }
  static void test(String name,String source,Class<?>[] types,Object[] args,Object expected,Class<?> error) {
    FunnyCompiler.CompilationResult result;
    try { result=new FunnyCompiler().compile(source); }
    catch(Throwable t) { checks+=2; failed+=2; System.out.println("FAIL "+name+" COMPILE "+root(t)); return; }
    for(int mode=0;mode<2;mode++) {
      checks++;
      try {
        byte[] bytes=mode==0 ? new JVMGenerator("Before").generate(result.ast(),result.ir()) : result.jvmBytecode();
        Class<?> c=new Loader().load(bytes);
        Method method=c.getMethod("main",types);
        if(expected instanceof int[] && method.getReturnType()!=int[].class)
          throw new AssertionError("ABI "+method.getReturnType());
        Object[] actualArgs=copyArgs(args);
        Object value=null;
        Throwable caught=null;
        try { value=method.invoke(null,actualArgs); } catch(Throwable t){caught=root(t);}
        if(error!=null) {
          if(caught==null || !error.isInstance(caught))
            throw new AssertionError("expected "+error+" but "+caught+" value "+show(value));
        } else {
          if(caught!=null)throw caught;
          if(!Objects.deepEquals(expected,value))
            throw new AssertionError("expected "+show(expected)+" actual "+show(value));
        }
        if(!Arrays.deepEquals(args,actualArgs))throw new AssertionError("input array changed");
        System.out.println("PASS "+name+" "+(mode==0?"before":"after"));
      } catch(Throwable t) {failed++;System.out.println("FAIL "+name+" "+(mode==0?"before":"after")+" "+root(t));}
    }
  }
  static void reject(String name,String source) {
    checks++;
    try {new FunnyCompiler().compile(source);failed++;System.out.println("FAIL "+name+" accepted");}
    catch(FunnyCompiler.CompilationException e){System.out.println("PASS "+name+" rejected");}
    catch(Throwable e){failed++;System.out.println("FAIL "+name+" unexpected "+root(e));}
  }
  public static void main(String[] args) throws Exception {
    Class<?>[] none={};
    Object[] noargs={};
    test("empty_return","function main() returns a: int[] { }",none,noargs,new int[]{},null);
    test("return_growth","function main() returns a: int[] { a[0]=42; a[3]=17; }",none,noargs,new int[]{42,0,0,17},null);
    test("local_growth","function main() returns r: int[] uses a: int[] { a[0]=42; a[3]=17; r=a; }",none,noargs,new int[]{42,0,0,17},null);
    test("empty_local_length","function main() returns r: int uses a: int[] { r=length(a); }",none,noargs,0,null);
    test("copy_isolation","function main(a: int[]) returns r: int { b=a; b[1]=7; r=a[1]*100+b[1]; }",new Class<?>[]{int[].class},new Object[]{new int[]{3,5}},507,null);
    test("copy_growth","function main(a: int[]) returns r: int[] { b=a; b[4]=9; r=b; }",new Class<?>[]{int[].class},new Object[]{new int[]{3,5}},new int[]{3,5,0,0,9},null);
    test("inferred_empty_branch","function main(a: int[], flag: int) returns r: int[] { if (flag>0) { b=a; } b[2]=8; r=b; }",new Class<?>[]{int[].class,int.class},new Object[]{new int[]{4},0},new int[]{0,0,8},null);
    test("tuple_two","function pair(x: int) returns a: int, b: int { a=x; b=x+1; } function main() returns r: int, s: int { r,s=pair(4); }",none,noargs,new int[]{4,5},null);
    test("tuple_three","function triple() returns a: int, b: int, c: int { a=2; b=3; c=5; } function main() returns r: int, s: int, t: int { r,s,t=triple(); }",none,noargs,new int[]{2,3,5},null);
    test("tuple_reuse","function pair(x: int) returns a: int, b: int { a=x; b=x+1; } function main() returns r: int { a,b=pair(4); a,b=pair(b); r=a*10+b; }",none,noargs,56,null);
    test("tuple_unused","function pair() returns a: int, b: int { a=7; b=11; } function main() returns r: int { a,b=pair(); r=b; }",none,noargs,11,null);
    test("negative_write","function main() returns a: int[] { a[-1]=3; }",none,noargs,null,ArrayIndexOutOfBoundsException.class);
    test("out_of_bounds_read","function main(a: int[]) returns r: int { r=a[2]; }",new Class<?>[]{int[].class},new Object[]{new int[]{4}},null,ArrayIndexOutOfBoundsException.class);
    test("dead_division","function main(a: int) returns r: int { x=7/a; r=1; }",new Class<?>[]{int.class},new Object[]{0},null,ArithmeticException.class);
    reject("readonly_scalar","function main(a: int) returns r: int { a=2; r=a; }");
    reject("readonly_array","function main(a: int[]) returns r: int { a[0]=2; r=1; }");
    int authorGood=0,authorRejected=0,authorFailed=0;
    try(var stream=Files.list(Path.of("shell_code_test/tests"))) {
      for(Path p:stream.filter(p->p.toString().endsWith(".funny")).sorted().toList()) {
        boolean bad=p.getFileName().toString().equals("tuple_array_and_int.funny")
          ||p.getFileName().toString().equals("tuple_int_and_array.funny");
        try {
          new FunnyCompiler().compile(Files.readString(p));
          if(bad){authorFailed++;System.out.println("AUTHOR_EXPECTED_REJECTION_FAILED "+p.getFileName());}
          else authorGood++;
        } catch(FunnyCompiler.CompilationException e) {
          if(bad)authorRejected++;
          else {authorFailed++;System.out.println("AUTHOR_COMPILE_FAILED "+p.getFileName()+" "+e);}
        } catch(Throwable e) {authorFailed++;System.out.println("AUTHOR_COMPILE_FAILED "+p.getFileName()+" "+root(e));}
      }
    }
    System.out.println("AUTHOR_FIXTURE_COMPILATION positive="+authorGood+" expected_negative="+authorRejected+" failed="+authorFailed);
    System.out.println("INDEPENDENT_CHECKS total="+checks+" passed="+(checks-failed)+" failed="+failed);
    if(failed+authorFailed!=0)System.exit(1);
  }
}
