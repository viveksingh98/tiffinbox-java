// c10-unit24/harness/Decode24.java — a HARNESS decoder (never TiffinBox's; no TiffinBox JVM runs in unit 24): Spring Security 7.1.3's
// NimbusJwtDecoder over a folder of token files (names sorted), built two ways as an application would build it:
//   (1) NimbusJwtDecoder.withJwkSetUri(JWKS).build()   — the key set only
//   (2) JwtDecoders.fromIssuerLocation(ISSUER)          — discovery + key set + the issuer validator
// Per token: ACCEPTED + the claim NAMES (never a value), or REFUSED + the exception's class and message, then WHOSE words they are, read off
// the exception chain (no attribution typed): the outer message is Spring Security's; a cause from com.nimbusds is Nimbus JOSE+JWT's.
// Modes:
//   walk  JWKS ISSUER DIR   the two decoders over DIR, then BLOCK 3: the accepted JWS algorithm set of each decoder read by reflection
//                           (DefaultJWTProcessor -> its JWSKeySelector -> the algorithm set) and the Nimbus jar actually on the class path
//   wrong JWKS DIR          withJwkSetUri + setJwtValidator(JwtValidators.createDefault()) — the exercise's wrong solution — over DIR
// usage: java -cp <cp24.py's jars> Decode24.java MODE ...
import java.lang.reflect.*;
import java.nio.file.*;
import java.util.*;
import org.springframework.security.oauth2.jwt.*;

public class Decode24 {
    public static void main(String[] a) throws Exception {
        if (a[0].equals("walk")) {
            JwtDecoder byKeys = NimbusJwtDecoder.withJwkSetUri(a[1]).build();
            JwtDecoder byIssuer = JwtDecoders.fromIssuerLocation(a[2]);
            for (Path f : files(a[3])) {
                String t = Files.readString(f).strip();
                System.out.println(f.getFileName() + ":");
                System.out.println("  withJwkSetUri      -> " + run(byKeys, t));
                System.out.println("  fromIssuerLocation -> " + run(byIssuer, t));
            }
            System.out.println("ALGORITHMS (BLOCK 3, read by reflection AFTER the decodes above; no value typed):");
            System.out.println("  withJwkSetUri      -> " + algs(byKeys));
            System.out.println("  fromIssuerLocation -> " + algs(byIssuer));
            Class<?> jws = Class.forName("com.nimbusds.jose.JWSAlgorithm");
            String loc = jws.getProtectionDomain().getCodeSource().getLocation().getPath();
            System.out.println("  Nimbus on the class path: " + loc.substring(loc.lastIndexOf('/') + 1) + " (dir " + Path.of(loc).getParent().getFileName() + ")");
            String sloc = NimbusJwtDecoder.class.getProtectionDomain().getCodeSource().getLocation().getPath();
            System.out.println("  NimbusJwtDecoder from: " + sloc.substring(sloc.lastIndexOf('/') + 1));
        } else if (a[0].equals("wrong")) {
            NimbusJwtDecoder d = NimbusJwtDecoder.withJwkSetUri(a[1]).build();
            d.setJwtValidator(JwtValidators.createDefault());
            for (Path f : files(a[2])) System.out.println("  " + f.getFileName() + " -> " + run(d, Files.readString(f).strip()));
        }
    }

    static List<Path> files(String dir) throws Exception {
        List<Path> fs = new ArrayList<>();
        try (var s = Files.list(Path.of(dir))) { s.sorted().forEach(fs::add); }
        return fs;
    }

    static String run(JwtDecoder d, String t) {
        try {
            Jwt j = d.decode(t);
            return "ACCEPTED alg=" + j.getHeaders().get("alg") + " claims(" + j.getClaims().size() + ")=" + new TreeSet<>(j.getClaims().keySet());
        } catch (Exception e) {
            StringBuilder s = new StringBuilder("REFUSED " + e.getClass().getSimpleName() + ": " + e.getMessage());
            s.append("\n       whose: outer ").append(e.getClass().getName());
            Throwable c = e.getCause();
            while (c != null) {
                s.append(" | cause ").append(c.getClass().getName()).append(": ").append(c.getMessage());
                c = c.getCause();
            }
            if (e.getCause() == null) s.append(" | no cause (the whole message is the outer class's)");
            return s.toString();
        }
    }

    static String algs(JwtDecoder d) throws Exception {
        Object proc = field(d, "jwtProcessor");
        Object sel = proc.getClass().getMethod("getJWSKeySelector").invoke(proc);
        if (sel == null) return "no JWSKeySelector";
        StringBuilder s = new StringBuilder(sel.getClass().getName());
        for (Class<?> k = sel.getClass(); k != null && k != Object.class; k = k.getSuperclass()) {
            for (Field f : k.getDeclaredFields()) {
                if (Modifier.isStatic(f.getModifiers())) continue;
                f.setAccessible(true);
                Object v = f.get(sel);
                if (v instanceof Collection<?> col) s.append(" ").append(f.getName()).append("=").append(new TreeSet<>(col.stream().map(String::valueOf).toList()));
                else if (v != null && v.getClass().getName().equals("com.nimbusds.jose.JWSAlgorithm")) s.append(" ").append(f.getName()).append("=").append(v);
            }
        }
        return s.toString();
    }

    static Object field(Object o, String name) throws Exception {
        for (Class<?> k = o.getClass(); k != null; k = k.getSuperclass()) {
            try { Field f = k.getDeclaredField(name); f.setAccessible(true); return f.get(o); } catch (NoSuchFieldException e) { }
        }
        throw new NoSuchFieldException(name + " on " + o.getClass().getName());
    }
}
