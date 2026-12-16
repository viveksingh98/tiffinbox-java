package ev09h;

import java.lang.reflect.Field;
import java.lang.reflect.Modifier;
import java.util.ArrayList;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.TreeSet;

import org.springframework.boot.autoconfigure.service.connection.ConnectionDetails;
import org.springframework.test.context.TestContext;
import org.springframework.test.context.TestExecutionListener;
import org.springframework.util.ClassUtils;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.wait.strategy.WaitStrategy;

/**
 * Course 11, unit 09 (LABELLED harness, package ev09h, outside com.tiffinbox's scan; registered in a scratch copy's spring.factories only).
 * After each test class that loaded a context, one census per class, read off the RUNNING objects:
 * EV09K - every static container field of the test class: its runtime class, the jar that class was loaded from (a Testcontainers module
 * jar, or the core jar testcontainers-VERSION.jar), the image name Testcontainers was given, the exposed ports, and the wait strategy the
 * container holds (its class and its own settings, read by reflection - what the container waited for before the first test);
 * EV09D - the context's ConnectionDetails beans: bean name = class, and the ConnectionDetails interface(s) each implements.
 */
public class Ev09Census implements TestExecutionListener {

    @Override
    public void afterTestClass(TestContext tc) {
        Class<?> c = tc.getTestClass();
        String cn = c.getName().replace("com.tiffinbox.web.", "");
        for (Field f : c.getDeclaredFields()) {
            if (!Modifier.isStatic(f.getModifiers()) || !GenericContainer.class.isAssignableFrom(f.getType())) continue;
            try {
                f.setAccessible(true);
                GenericContainer<?> g = (GenericContainer<?>) f.get(null);
                System.out.println("EV09K " + cn + " field " + f.getName() + " · class " + g.getClass().getName()
                        + " · loaded from " + jar(g.getClass()) + " · image " + g.getDockerImageName()
                        + " · exposed " + g.getExposedPorts() + " · waits for " + describe(waitStrategy(g)));
            } catch (Exception e) {
                System.out.println("EV09K " + cn + " field " + f.getName() + " · not read: " + e);
            }
        }
        if (!tc.hasApplicationContext()) { System.out.println("EV09D " + cn + " no context"); return; }
        Map<String, String> m = new TreeMap<>();
        tc.getApplicationContext().getBeansOfType(ConnectionDetails.class, false, false).forEach((n, b) -> {
            TreeSet<String> ifs = new TreeSet<>();
            for (Class<?> i : ClassUtils.getAllInterfacesForClassAsSet(b.getClass()))
                if (ConnectionDetails.class.isAssignableFrom(i) && i != ConnectionDetails.class) ifs.add(i.getSimpleName());
            m.put(n, b.getClass().getName().replaceAll("\\$\\$.*", "") + " " + ifs);
        });
        System.out.println("EV09D " + cn + " connectionDetails " + m.size() + " " + m);
    }

    /** The jar a class came from: its file name only. */
    static String jar(Class<?> k) {
        String p = k.getProtectionDomain().getCodeSource().getLocation().getPath();
        String n = p.substring(p.lastIndexOf('/') + 1);
        return n + (n.matches("testcontainers-[0-9.]+\\.jar") ? " (the core jar)" : n.startsWith("testcontainers-") ? " (a module jar)" : " (not a Testcontainers jar)");
    }

    /** GenericContainer's own field waitStrategy, read by reflection (the value the container started with). */
    static Object waitStrategy(GenericContainer<?> g) throws Exception {
        Field w = GenericContainer.class.getDeclaredField("waitStrategy");
        w.setAccessible(true);
        return w.get(g);
    }

    /** A wait strategy's class and its own settings (fields of simple types), sorted by name; nested strategies described the same way. */
    static String describe(Object w) {
        if (w == null) return "null";
        List<String> out = new ArrayList<>();
        for (Class<?> k = w.getClass(); k != null && k != Object.class; k = k.getSuperclass()) {
            for (Field f : k.getDeclaredFields()) {
                if (Modifier.isStatic(f.getModifiers())) continue;
                try {
                    f.setAccessible(true);
                    Object v = f.get(w);
                    String s;
                    if (v instanceof WaitStrategy) s = describe(v);
                    else if (v instanceof Collection<?> col && !col.isEmpty() && col.iterator().next() instanceof WaitStrategy) {
                        List<String> in = new ArrayList<>(); for (Object o : col) in.add(describe(o)); s = in.toString();
                    } else if (v == null || v instanceof CharSequence || v instanceof Number || v instanceof Boolean || v instanceof Collection<?> || v instanceof Enum<?>) s = String.valueOf(v);
                    else if (f.getName().equals("startupTimeout") || f.getName().contains("Timeout") || f.getName().contains("timeout")) continue;
                    else s = "<" + v.getClass().getSimpleName() + ">";
                    if (f.getName().toLowerCase().contains("timeout")) continue;
                    out.add(f.getName() + "=" + s);
                } catch (Exception e) { out.add(f.getName() + "=<not read>"); }
            }
        }
        out.sort(null);
        return (w.getClass().getSimpleName() + out).replace("\n", "\\n").replace("\r", "\\r");
    }
}
