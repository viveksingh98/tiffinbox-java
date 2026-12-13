package ev16h;

import java.lang.reflect.Field;
import java.util.Map;
import java.util.TreeMap;

/** Course 11 unit 16 harness (package ev16h, outside com.tiffinbox - S11.39): one printing helper for both sides. Masks the port and identity hashes. */
public final class Lines {

    private Lines() {
    }

    /** The loopback server's port is chosen by the JDK; every printed text carries it masked. */
    public static String mask(String s) {
        return String.valueOf(s).replace("\r", "").replace("\n", " | ")
                .replaceAll("127\\.0\\.0\\.1:\\d+", "127.0.0.1:<port>")
                .replaceAll("@[0-9a-f]{4,8}\\b", "@<hash>");
    }

    public static void say(String line) {
        System.out.println("EV16 " + mask(line));
    }

    /** Runs the call; prints "no exception" or the exception's class, its text, and the first Spring frame that raised it (class#method). */
    public static void row(String label, Runnable call) {
        try {
            call.run();
            say(label + " :: no exception");
        } catch (Throwable t) {
            say(label + " :: " + t.getClass().getName() + ": " + t.getMessage());
            say(label + " :: raised in " + firstSpringFrame(t) + " · cause " + (t.getCause() == null ? "none" : t.getCause().getClass().getName() + ": " + t.getCause().getMessage()));
        }
    }

    static String firstSpringFrame(Throwable t) {
        for (StackTraceElement e : t.getStackTrace()) {
            if (e.getClassName().startsWith("org.springframework.")) {
                return e.getClassName() + "#" + e.getMethodName();
            }
        }
        return "none";
    }

    /** The header KEYS a side saw, sorted, with their count; the values that cannot vary run to run are printed where the lesson names them. */
    public static String keys(Map<String, ? extends java.util.List<String>> headers) {
        TreeMap<String, java.util.List<String>> t = new TreeMap<>(String.CASE_INSENSITIVE_ORDER);
        headers.forEach((k, v) -> t.put(k, v));
        return "keys " + t.size() + " " + t.keySet() + " · Upgrade " + valueOf(t, "Upgrade") + " · Connection " + valueOf(t, "Connection");
    }

    private static String valueOf(TreeMap<String, java.util.List<String>> t, String k) {
        return t.containsKey(k) ? String.valueOf(t.get(k)) : "absent";
    }

    /** Reads a private field (the RestClient's request factory, the factory's HttpClient) - the class name is what is printed. */
    public static Object field(Object o, String name) {
        for (Class<?> c = o.getClass(); c != null; c = c.getSuperclass()) {
            try {
                Field f = c.getDeclaredField(name);
                f.setAccessible(true);
                return f.get(o);
            } catch (NoSuchFieldException e) {
                // the superclass next
            } catch (IllegalAccessException e) {
                return "unreadable: " + e.getMessage();
            }
        }
        return "no field " + name;
    }
}
