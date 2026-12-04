package iwtest;
import java.lang.instrument.Instrumentation;
public final class RuntimeAgent {
    public static Instrumentation instrumentation;
    public static void premain(String args,Instrumentation i){instrumentation=i;}
}
