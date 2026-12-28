import java.nio.file.*;
class Check {
 public static void main(String[] a)throws Exception{
 var vm="se.krka.kahlua.vm.";
 var p=Class.forName("se.krka.kahlua.j2se.J2SEPlatform");
 var t=Class.forName(vm+"KahluaTable");
 var e=p.getMethod("newEnvironment").invoke(p.getMethod("getInstance").invoke(null));
 var k=Class.forName(vm+"KahluaThread");
 var th=k.getConstructor(Class.forName(vm+"Platform"),t).newInstance(p.getMethod("getInstance").invoke(null),e);
 for(String f:a){var c=Class.forName("se.krka.kahlua.luaj.compiler.LuaCompiler").getMethod("loadstring",String.class,String.class,t).invoke(null,Files.readString(Path.of(f)),f,e);
 System.out.println("compiled "+f);
 System.out.println(k.getMethod("call",Object.class,Object[].class).invoke(th,c,new Object[0]));}
 }
}

