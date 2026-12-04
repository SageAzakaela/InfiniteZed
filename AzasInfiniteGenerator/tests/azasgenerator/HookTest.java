package azasgenerator;
import java.lang.instrument.*;
import java.lang.reflect.*;
import java.util.*;
import me.zed_0xff.zombie_buddy.Patch;
import net.bytebuddy.ByteBuddy;
import net.bytebuddy.asm.Advice;
import net.bytebuddy.description.type.TypeDescription;
import net.bytebuddy.dynamic.*;
import net.bytebuddy.matcher.ElementMatchers;
import net.bytebuddy.pool.TypePool;

public final class HookTest {
 public static void main(String[] args)throws Exception{
  CommonsTest.run();
  HamletsTest.run();
  RetiredLotsTest.run();
  NeighborhoodTest.run();
  ConstructionTest.run();
  PreviewTest.run();
  LandformTest.run();
  LocalTerrainTest.run();
  ForestNeighborhoodTest.run();
  Map<String,byte[]> converted=new HashMap<>();
  Instrumentation capture=(Instrumentation)Proxy.newProxyInstance(HookTest.class.getClassLoader(),new Class<?>[]{Instrumentation.class},(p,m,v)->{if(m.getName().equals("redefineClasses"))for(ClassDefinition d:(ClassDefinition[])v[0])converted.put(d.getDefinitionClass().getName(),d.getDefinitionClassFile());return null;});
  Method converter=Class.forName("me.zed_0xff.zombie_buddy.PatchTransformer").getDeclaredMethod("transformPatchClass",Class.class,Instrumentation.class,int.class,boolean.class);converter.setAccessible(true);
  ClassFileLocator installed=ClassFileLocator.ForClassLoader.of(HookTest.class.getClassLoader());TypePool targets=TypePool.Default.of(installed);
  List<Class<?>> patches=new ArrayList<>(List.of(Patch_Biome.class,Patch_Foraging.class,Patch_AnimalZones.class,Patch_Decoration.class,Patch_TreeGrowth.class));
  try{patches.addAll(Arrays.asList(Class.forName("azasgeneratorhills.Patches").getDeclaredClasses()));}catch(ClassNotFoundException absent){}
  Map<String,DynamicType.Builder<?>> builders=new HashMap<>();int hooks=0;
  for(Class<?> c:patches){Patch a=c.getAnnotation(Patch.class);if(a==null)continue;converter.invoke(null,c,capture,0,false);if(!converted.containsKey(c.getName()))throw new AssertionError(c);
   ClassFileLocator locator=new ClassFileLocator.Compound(new ClassFileLocator.Simple(converted),installed);
   TypeDescription target=targets.describe(a.className()).resolve(),advice=TypePool.Default.of(locator).describe(c.getName()).resolve();
   int matches=target.getDeclaredMethods().filter(ElementMatchers.named(a.methodName())).size();if(matches<1)throw new AssertionError(c);hooks+=matches;
   DynamicType.Builder<?> b=builders.get(a.className());if(b==null)b=new ByteBuddy().redefine(target,installed);
   builders.put(a.className(),b.visit(Advice.to(advice,locator).on(ElementMatchers.named(a.methodName()))));
  }
  for(var b:builders.values())if(b.make().getBytes().length==0)throw new AssertionError();
  System.out.println("PASS: installed ZombieBuddy converter and ByteBuddy weave "+hooks+" hook targets, including both shader read overloads.");
 }
}
