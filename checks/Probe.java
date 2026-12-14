import ast.Ast;
import cfg.*;
import codegen.IrGenerator;
import ir.*;
import lexer.Lexer;
import liveness.LivenessAnalysis;
import opt.OptPipeline;
import parser.Parser;
import ra.*;
import semantics.SemanticAnalyzer;
import java.util.*;

public final class Probe {
  static dfa.DFAState lex;
  static int checks=0, failed=0;
  static {
    var graph=nfa.ThompsonBuilder.buildFunnyLexerNFA();
    List<dfa.DFAState> states=new ArrayList<>();
    var first=dfa.SubsetConstruction.convert(graph,states);
    lex=dfa.HopcroftMinimizer.minimize(states,first,new ArrayList<>());
  }
  static IrProgram compile(String source) {
    var parsed=new Parser(Lexer.scan(source,lex)).parse();
    if(!parsed.errors().isEmpty())throw new IllegalArgumentException("parse "+parsed.errors());
    var sema=new SemanticAnalyzer(true).analyze(parsed.module());
    if(sema.hasErrors())throw new IllegalArgumentException("semantic "+sema.errorStrings());
    return new IrGenerator(sema.annotated()).generate(parsed.module(),List.of());
  }
  static Object read(Operand a,Map<Operand,Object> env) {
    if(a instanceof Const c)return (int)c.value();
    if(!env.containsKey(a))throw new IllegalStateException("undefined "+a);
    return env.get(a);
  }
  static int num(Operand a,Map<Operand,Object> env){return (Integer)read(a,env);}
  static int binary(String op,int a,int b) {
    return switch(op){case "+"->a+b;case "-"->a-b;case "*"->a*b;case "/"->a/b;
      case "=="->a==b?1:0;case "!="->a!=b?1:0;case "<"->a<b?1:0;case "<="->a<=b?1:0;
      case ">"->a>b?1:0;case ">="->a>=b?1:0;case "and"->a!=0&&b!=0?1:0;
      case "or"->a!=0||b!=0?1:0;case "->"->a==0||b!=0?1:0;
      default->throw new IllegalStateException("unknown op "+op);};
  }
  static int[] set(int[] a,int i,int v) {
    if(i<0)throw new ArrayIndexOutOfBoundsException();
    int[] b=Arrays.copyOf(a,Math.max(a.length,i+1));b[i]=v;return b;
  }
  static List<Object> run(IrProgram p,String name,List<Object> args,int depth) {
    if(depth>100)throw new IllegalStateException("depth limit");
    if(name.equals("length"))return List.of(((int[])args.get(0)).length);
    if(name.equals("set"))return List.of(set((int[])args.get(0),(Integer)args.get(1),(Integer)args.get(2)));
    IrFunction f=p.functions().stream().filter(x->x.name().equals(name)).findFirst().orElseThrow();
    Map<Operand,Object> env=new HashMap<>();
    for(int i=0;i<args.size();i++)env.put(f.params().get(i),args.get(i));
    List<Instr> code=f.code();Map<String,Integer> labels=new HashMap<>();
    for(int i=0;i<code.size();i++)if(code.get(i) instanceof Instr.Label l)labels.put(l.name(),i);
    for(int pc=0,steps=0;pc<code.size();pc++){
      if(++steps>10000)throw new IllegalStateException("step limit");
      Instr in=code.get(pc);
      switch(in){
        case Instr.Label l -> {}
        case Instr.ConstI c -> env.put(c.dst(),(int)c.value());
        case Instr.Move m -> env.put(m.dst(),read(m.src(),env));
        case Instr.AssignVar a -> env.put(a.dst(),read(a.src(),env));
        case Instr.BinOp b -> env.put(b.dst(),binary(b.op(),num(b.a(),env),num(b.b(),env)));
        case Instr.UnOp u -> env.put(u.dst(),u.op().equals("-")?-num(u.a(),env):(num(u.a(),env)==0?1:0));
        case Instr.Index i -> env.put(i.dst(),((int[])read(i.arr(),env))[num(i.idx(),env)]);
        case Instr.Length l -> env.put(l.dst(),((int[])read(l.arr(),env)).length);
        case Instr.Set s -> env.put(s.dst(),set((int[])read(s.arr(),env),num(s.idx(),env),num(s.val(),env)));
        case Instr.Call c -> {List<Object> a=c.args().stream().map(o->read(o,env)).toList();env.put(c.dst(),run(p,c.fname(),a,depth+1).get(0));}
        case Instr.TupleCall c -> {List<Object> a=c.args().stream().map(o->read(o,env)).toList();List<Object> r=run(p,c.fname(),a,depth+1);for(int i=0;i<c.dsts().size();i++)env.put(c.dsts().get(i),r.get(i));}
        case Instr.TupleAssignVar a -> {List<Object> v=a.srcs().stream().map(o->read(o,env)).toList();for(int i=0;i<a.dsts().size();i++)env.put(a.dsts().get(i),v.get(i));}
        case Instr.Branch b -> pc=labels.get(num(b.cond(),env)!=0?b.thenLabel():b.elseLabel());
        case Instr.Jump j -> pc=labels.get(j.target());
        case Instr.Return r -> {return f.returns().stream().map(o->read(o,env)).toList();}
        case Instr.Assert a -> {if(num(a.cond(),env)==0)throw new AssertionError("assert");}
        case Instr.Assume a -> {}
      }
    }
    throw new IllegalStateException("no return");
  }
  static String outcome(IrProgram p,List<Object> args) {
    try{return "value="+format(run(p,"f",args,0));}
    catch(Throwable t){return "error="+t.getClass().getSimpleName();}
  }
  static String format(List<Object> xs){return xs.stream().map(x->x instanceof int[] a?Arrays.toString(a):String.valueOf(x)).toList().toString();}
  static void check(String id,boolean ok,String detail){checks++;if(!ok)failed++;System.out.println((ok?"PASS ":"FAIL ")+id+" "+detail);}
  static void test(String id,String src,List<Object> args,String expected) {
    try {
      IrProgram p=compile(src);String before=outcome(p,args);
      for(var f:p.functions())new OptPipeline(true,true,true,true).run(f);
      String after=outcome(p,args);
      check(id,before.equals(expected)&&after.equals(expected),"expected="+expected+" before="+before+" after="+after);
      if(!before.equals(after))System.out.println("OPTIMIZED "+id+"\n"+IrPrinter.pretty(p));
    }catch(Throwable e){check(id,false,e.toString());}
  }
  static void graphChecks() {
    var f=compile("f(a:int,b:int) returns r:int {r=a+b;}").functions().get(0);
    var g=InterferenceGraph.build(CfgBuilder.build(f));var colors=new GreedyColoring(g);var c=colors.color();
    check("input_interference",g.neighbors(new Var("f.a")).contains(new Var("f.b")),"a="+c.get(new Var("f.a"))+" b="+c.get(new Var("f.b")));
    f=compile("f() returns r:int,s:int {r=1;s=2;}").functions().get(0);
    var cfg=CfgBuilder.build(f);var live=new LivenessAnalysis(cfg);live.compute();
    g=InterferenceGraph.build(cfg);colors=new GreedyColoring(g);c=colors.color();
    check("return_interference",g.neighbors(new Var("f.r")).contains(new Var("f.s")),"r="+c.get(new Var("f.r"))+" s="+c.get(new Var("f.s")));
    var retBlock=cfg.blocks.get(cfg.blocks.size()-1);
    var liveBeforeReturn=live.liveAfterInstr(retBlock,retBlock.instructions().size()-2);
    check("return_liveness",liveBeforeReturn.containsAll(f.returns()),"live_before_ret="+liveBeforeReturn);
    f=compile("f(a:int,b:int) returns r:int {r=(a+1)*(b+2);}").functions().get(0);
    g=InterferenceGraph.build(CfgBuilder.build(f));c=new GreedyColoring(g).color();
    boolean valid=true;for(var n:g.nodes)for(var other:g.neighbors(n))if(c.get(n).equals(c.get(other)))valid=false;
    check("color_existing_edges",valid,"nodes="+g.nodes.size()+" colors="+new HashSet<>(c.values()).size());
  }
  static void crossBlock() {
    Temp t=new Temp(0);Var r=new Var("f.r");
    IrFunction f=new IrFunction("f","() -> (int)",List.of(),List.of(r),List.of());
    f.emitAll(List.of(new Instr.ConstI(t,7),new Instr.Jump("next"),new Instr.Label("next"),new Instr.AssignVar(r,t),new Instr.Return()));
    IrProgram p=new IrProgram(List.of());p.add(f);String before=outcome(p,List.of());new OptPipeline(true,true,true,true).run(f);String after=outcome(p,List.of());
    check("ir_temp_live_out",before.equals(after),"before="+before+" after="+after);
  }
  static void flags() {
    var parsed=cli.CliArgs.parse(new String[]{"--ir","--no-opt"});
    check("cli_disable_all",!(parsed.algsimp||parsed.constprop||parsed.cse||parsed.dce),"flags parsed");
    parsed=cli.CliArgs.parse(new String[]{"--ir","--no-constprop"});
    check("cli_disable_one",!parsed.constprop&&parsed.algsimp&&parsed.cse&&parsed.dce,"flags parsed");
  }
  public static void main(String[] args) {
    test("arithmetic","f() returns r:int uses x {x=5;r=x+4+3;}",List.of(),"value=[12]");
    test("branch_true","f(a:int) returns r:int {if(a>0){r=1;}else{r=2;}}",List.of(3),"value=[1]");
    test("branch_false","f(a:int) returns r:int {if(a>0){r=1;}else{r=2;}}",List.of(-3),"value=[2]");
    test("loop","f(n:int) returns r:int uses i {r=0;i=0;while(i<n){r=r+i;i=i+1;}}",List.of(7),"value=[21]");
    test("recursion","f(n:int) returns r:int {if(n==0){r=1;}else{r=n*f(n-1);}}",List.of(6),"value=[720]");
    test("tuple","f(a:int,b:int) returns x:int,y:int {x,y=pair(b,a);} pair(p:int,q:int) returns u:int,v:int {u=p;v=q;}",List.of(3,8),"value=[8, 3]");
    test("cse","f(a:int,b:int) returns r:int uses x,y {x=a+b;y=a+b;r=x+y;}",List.of(3,8),"value=[22]");
    test("cse_write","f(a:int,b:int) returns r:int uses x,y {x=a;y=x+b;x=b;r=y+x+b;}",List.of(3,8),"value=[27]");
    test("array_sum","f(a:int[]) returns r:int uses i,n {r=0;i=0;n=length(a);while(i<n){r=r+a[i];i=i+1;}}",List.of(new int[]{3,7,-4}),"value=[6]");
    test("array_copy","f(a:int[]) returns r:int uses b:int[] {b=a;b[0]=42;r=a[0]+b[0];}",List.of(new int[]{5}),"value=[47]");
    test("array_extend","f(a:int[]) returns r:int uses b:int[] {b=a;b[3]=17;r=length(b)+b[1]+b[3];}",List.of(new int[]{5}),"value=[21]");
    test("div_nonzero","f(a:int) returns r:int {r=(12/a)*0;}",List.of(3),"value=[0]");
    test("div_zero","f(a:int) returns r:int {r=(12/a)*0;}",List.of(0),"error=ArithmeticException");
    test("array_valid","f(a:int[]) returns r:int {r=a[0]*0;}",List.of(new int[]{5}),"value=[0]");
    test("array_oob","f(a:int[]) returns r:int {r=a[0]*0;}",List.of(new int[]{}),"error=ArrayIndexOutOfBoundsException");
    test("overflow_add","f() returns r:int {if(2147483647+1<0){r=1;}else{r=0;}}",List.of(),"value=[1]");
    test("overflow_mul","f() returns r:int {if(65536*65536==0){r=1;}else{r=0;}}",List.of(),"value=[1]");
    test("overflow_neg","f() returns r:int uses x {x=-2147483647-1;if(x / -1 <0){r=1;}else{r=0;}}",List.of(),"value=[1]");
    test("reassign","f(a:int) returns r:int uses x {x=3;x=a;r=x+1;}",List.of(10),"value=[11]");
    graphChecks();crossBlock();flags();
    System.out.println("INDEPENDENT SUMMARY checks="+checks+" passed="+(checks-failed)+" failed="+failed);
  }
}
