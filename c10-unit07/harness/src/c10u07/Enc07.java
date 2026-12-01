package c10u07;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Map;
import java.util.TreeSet;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.authentication.dao.DaoAuthenticationProvider;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetailsPasswordService;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.factory.PasswordEncoderFactories;
import org.springframework.security.crypto.password.DelegatingPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;
import org.springframework.security.provisioning.JdbcUserDetailsManager;

/**
 * Course 10 unit 07's harness (labelled; never TiffinBox's): Spring Security 7.1.3's encoders on the anchor's own jars.
 * Usage: Enc07 PASSWORD-FILE MODE [FIXTURE]. The password is a throwaway generated per run into a 600 file; it is never printed.
 * EVERY hash this program makes is a run value: it prints SHAPES only (prefix, $2a$10$<53>, lengths, the parameters) and comparisons
 * (equal / differ / matches) — never the salt or digest characters. The ONE full hash it may print is the fixture's demo value (mode shown),
 * labelled "demo value, never valid" on the same line. No clock is read anywhere (no nanoTime, no currentTimeMillis): cost is a number
 * read off a hash, and the work ratio is derived from two such numbers.
 */
public class Enc07 {
    public static void main(String[] a) throws Exception {
        String pw = Files.readString(Path.of(a[0])).strip();
        switch (a[1]) {
            case "default" -> fdefault(pw);
            case "salt" -> salt(pw);
            case "compare" -> compare(pw);
            case "nobc" -> nobc(pw);
            case "noop" -> noop(pw);
            case "upgrade" -> upgrade(pw);
            case "cost" -> cost(pw);
            case "shown" -> shown(pw, a[2]);
            default -> throw new IllegalArgumentException("mode " + a[1]);
        }
    }

    static DelegatingPasswordEncoder delegating() { return (DelegatingPasswordEncoder) PasswordEncoderFactories.createDelegatingPasswordEncoder(); }

    /** the shape of a stored password: the salt + digest characters never leave this method */
    static String shape(String s) {
        if (s.startsWith("{noop}")) return "{noop}<the password itself>";
        String t = s.replaceAll("\\$2([aby])\\$(\\d\\d)\\$[./A-Za-z0-9]{53}", "\\$2$1\\$$2\\$<53>");
        t = t.replaceAll("^(\\{[^}]*\\})?(\\$argon2[a-z]+\\$v=\\d+\\$m=\\d+,t=\\d+,p=\\d+)\\$[A-Za-z0-9+/]+\\$[A-Za-z0-9+/]+$", "$1$2\\$<salt>\\$<digest>");
        t = t.replaceAll("^(\\{[^}]*\\})?\\$([0-9a-f]+)\\$[A-Za-z0-9+/=]+\\$[A-Za-z0-9+/=]+$", "$1\\$$2\\$<salt>\\$<digest>");
        t = t.replaceAll("^(\\{[^}]*\\})?[0-9a-f]{64,}$", "$1<hex " + (s.length() - (s.indexOf('}') + 1)) + ">");
        return t;
    }

    static String prefix(String h) { return h.startsWith("{") ? h.substring(0, h.indexOf('}') + 1) : "<none>"; }
    static String body(String h) { return h.startsWith("{") ? h.substring(h.indexOf('}') + 1) : h; }

    static void fdefault(String pw) {
        DelegatingPasswordEncoder d = delegating();
        String h = d.encode(pw);
        System.out.println("PasswordEncoderFactories.createDelegatingPasswordEncoder(), encode(the run's password):");
        System.out.println("  prefix " + prefix(h) + " · shape " + shape(h) + " · length " + h.length() + " (prefix " + prefix(h).length() + " + hash " + body(h).length() + ")");
        String[] f = body(h).split("\\$");
        System.out.println("  read off the string: algorithm version " + f[1] + " · cost " + Integer.parseInt(f[2]) + " · then 22 salt + 31 digest characters (53, shown as <53>)");
        System.out.println("  matches(the right password) " + d.matches(pw, h) + " · matches(a wrong one) " + d.matches(pw + "x", h));
        try { d.matches(pw, body(h)); System.out.println("  matches(a hash with no {id}) did not throw"); }
        catch (IllegalArgumentException e) { System.out.println("  matches(a hash with no {id}) -> " + e.getClass().getSimpleName() + ": " + e.getMessage()); }
    }

    static void salt(String pw) {
        DelegatingPasswordEncoder d = delegating();
        String h1 = d.encode(pw), h2 = d.encode(pw);
        String s1 = body(h1).substring(7, 29), s2 = body(h2).substring(7, 29);
        System.out.println("one password, encoded twice by the same encoder (neither hash printed):");
        System.out.println("  shapes " + shape(h1) + " and " + shape(h2) + " · shapes equal " + shape(h1).equals(shape(h2)));
        System.out.println("  the two hashes differ: " + (!h1.equals(h2) ? "yes" : "no") + " · their 22-character salts differ: " + (!s1.equals(s2) ? "yes" : "no"));
        System.out.println("  both match the password: " + (d.matches(pw, h1) && d.matches(pw, h2) ? "yes" : "no"));
        // the mask's control: a REAL difference still shows through the shape (cost 12 vs cost 10)
        String c12 = "{bcrypt}" + new BCryptPasswordEncoder(12).encode(pw);
        System.out.println("  the shape's control: a cost-12 hash's shape " + shape(c12) + " differs from the cost-10 shape: " + (!shape(c12).equals(shape(h1)) ? "yes" : "no"));
    }

    @SuppressWarnings("unchecked")
    static PasswordEncoder idEncoder(String id) throws Exception {
        var f = DelegatingPasswordEncoder.class.getDeclaredField("idToPasswordEncoder"); f.setAccessible(true);
        Map<String, PasswordEncoder> m = (Map<String, PasswordEncoder>) f.get(delegating());
        PasswordEncoder pe = m.get(id); if (pe == null) throw new IllegalArgumentException("no encoder for id " + id);
        return pe;
    }

    static String params(String id, String e) {
        if (id.startsWith("bcrypt")) return "version " + e.split("\\$")[1] + " · cost " + Integer.parseInt(e.split("\\$")[2]);
        if (id.startsWith("argon2")) { var m = java.util.regex.Pattern.compile("^\\$(argon2[a-z]+)\\$v=(\\d+)\\$m=(\\d+),t=(\\d+),p=(\\d+)\\$").matcher(e); m.find();
            return m.group(1) + " v=" + m.group(2) + " · memory m=" + m.group(3) + " KiB · iterations t=" + m.group(4) + " · parallelism p=" + m.group(5); }
        if (id.startsWith("scrypt")) { String p = e.split("\\$")[1]; long v = Long.parseLong(p, 16);
            return "params field " + p + " (hex) -> log2N=" + (v >> 16) + " · r=" + ((v >> 8) & 0xff) + " · p=" + (v & 0xff); }
        if (id.startsWith("pbkdf2")) return "hex only (salt + digest); the iteration count is NOT in the string";
        return "stored = the password itself";
    }

    static void compare(String pw) throws Exception {
        System.out.println("the delegating encoder's ids (" + new TreeSet<>(((Map<?, ?>) field("idToPasswordEncoder")).keySet()).size() + "): " + new TreeSet<>(((Map<?, ?>) field("idToPasswordEncoder")).keySet()));
        System.out.println("each id's encoder, encode(the run's password) — the parameters READ OFF the string (no hash printed):");
        for (String id : List.of("bcrypt", "argon2@SpringSecurity_v5_8", "scrypt@SpringSecurity_v5_8", "pbkdf2@SpringSecurity_v5_8", "argon2", "scrypt", "pbkdf2")) {
            PasswordEncoder pe = idEncoder(id);
            String e = pe.encode(pw);
            System.out.println("  {" + id + "} " + params(id, e) + " · shape " + shape(e) + " · length " + e.length() + " · matches " + pe.matches(pw, e));
        }
        System.out.println("BouncyCastle on this class path: " + bcJar());
    }

    static Object field(String name) throws Exception { var f = DelegatingPasswordEncoder.class.getDeclaredField(name); f.setAccessible(true); return f.get(delegating()); }

    static String bcJar() {
        try { Class<?> c = Class.forName("org.bouncycastle.crypto.generators.SCrypt");
            String loc = c.getProtectionDomain().getCodeSource().getLocation().getPath(); return "yes, " + loc.substring(loc.lastIndexOf('/') + 1); }
        catch (ClassNotFoundException e) { return "no"; }
    }

    static void nobc(String pw) {
        System.out.println("BouncyCastle on this class path: " + bcJar());
        DelegatingPasswordEncoder d = delegating();
        System.out.println("the delegating encoder builds: yes · its default encode -> " + shape(d.encode(pw)));
        for (String id : List.of("argon2@SpringSecurity_v5_8", "scrypt@SpringSecurity_v5_8")) {
            try { PasswordEncoder pe = idEncoder(id); System.out.println("{" + id + "} encoder object built: yes (" + pe.getClass().getSimpleName() + ")");
                pe.encode(pw); System.out.println("{" + id + "} first encode: encoded"); }
            catch (Throwable t) { Throwable r = t; while (r.getCause() != null) r = r.getCause();
                System.out.println("{" + id + "} first encode -> " + t.getClass().getName() + " · root " + r.getClass().getName() + ": " + r.getMessage()); }
        }
    }

    static void noop(String pw) throws Exception {
        DelegatingPasswordEncoder d = delegating();
        String stored = "{noop}" + pw;
        System.out.println("a stored password {noop}<the password itself> (" + stored.length() + " characters = 6 + " + pw.length() + "):");
        System.out.println("  what follows the prefix equals the password as typed: " + stored.substring(6).equals(pw));
        System.out.println("  the delegating encoder matches it: " + d.matches(pw, stored) + " · a wrong password: " + d.matches(pw + "x", stored));
        PasswordEncoder pe = idEncoder("noop");
        System.out.println("  {noop}'s encoder (" + pe.getClass().getSimpleName() + ") encode(password) equals the password: " + pe.encode(pw).equals(pw));
    }

    static void upgrade(String pw) {
        DelegatingPasswordEncoder d = delegating();
        String b10 = "{bcrypt}" + new BCryptPasswordEncoder(10).encode(pw), b04 = "{bcrypt}" + new BCryptPasswordEncoder(4).encode(pw);
        @SuppressWarnings("deprecation") String sha = "{sha256}" + new org.springframework.security.crypto.password.StandardPasswordEncoder().encode(pw);
        System.out.println("the delegating encoder's upgradeEncoding(stored) — true = this stored form should be re-encoded:");
        System.out.println("  {bcrypt} cost 10 " + d.upgradeEncoding(b10) + " · {bcrypt} cost 4 " + d.upgradeEncoding(b04) + " · {sha256} " + d.upgradeEncoding(sha) + " · {noop} " + d.upgradeEncoding("{noop}" + pw));
        System.out.println("  new BCryptPasswordEncoder(12).upgradeEncoding(a cost-10 hash) " + new BCryptPasswordEncoder(12).upgradeEncoding(body(b10)));
        System.out.println("UserDetailsPasswordService: JdbcUserDetailsManager " + UserDetailsPasswordService.class.isAssignableFrom(JdbcUserDetailsManager.class)
                + " · InMemoryUserDetailsManager " + UserDetailsPasswordService.class.isAssignableFrom(InMemoryUserDetailsManager.class));
        System.out.println("at sign-in: DaoAuthenticationProvider (delegating encoder) + the manager as its UserDetailsPasswordService, user asha, one sign-in each:");
        for (String stored : new String[]{b04, "{noop}" + pw, b10, sha}) {
            InMemoryUserDetailsManager users = new InMemoryUserDetailsManager(User.withUsername("asha").password(stored).authorities("OWNER").build());
            DaoAuthenticationProvider p = new DaoAuthenticationProvider(users);
            p.setPasswordEncoder(delegating());
            p.setUserDetailsPasswordService(users);
            String before = shape(users.loadUserByUsername("asha").getPassword());
            String out;
            try { p.authenticate(UsernamePasswordAuthenticationToken.unauthenticated("asha", pw)); out = "signed in"; }
            catch (Exception e) { out = "REFUSED " + e.getClass().getSimpleName(); }
            String after = users.loadUserByUsername("asha").getPassword();
            System.out.println("  stored " + before + " -> " + out + " -> stored " + shape(after) + " · re-stored " + (!after.equals(stored) ? "yes" : "no"));
        }
    }

    static void cost(String pw) {
        String h10 = new BCryptPasswordEncoder(10).encode(pw), h12 = new BCryptPasswordEncoder(12).encode(pw);
        int c10 = Integer.parseInt(h10.split("\\$")[2]), c12 = Integer.parseInt(h12.split("\\$")[2]);
        System.out.println("two hashes of the run's password: " + shape(h10) + " and " + shape(h12));
        System.out.println("  cost read off the first " + c10 + " · off the second " + c12);
        System.out.println("  bcrypt's work = 2^cost rounds: 2^" + c12 + " / 2^" + c10 + " = " + (1L << c12) + " / " + (1L << c10) + " = " + ((1L << c12) / (1L << c10))
                + " (derived from the two numbers read off the hashes; no clock read)");
    }

    /** the fixture's demo hash shown as the lesson's one full hash; the demo password checked against it; the run's password refused by it */
    static void shown(String pw, String fixture) throws Exception {
        String hash = null, demoPw = null;
        for (String l : Files.readAllLines(Path.of(fixture))) {
            if (l.startsWith("U07 hash: ")) hash = l.substring(10);
            if (l.startsWith("U10 decoded: demo:")) demoPw = l.substring(18);
        }
        DelegatingPasswordEncoder d = delegating();
        System.out.println("U07 " + hash + " (demo value, never valid)");
        System.out.println("  its shape " + shape(hash) + " · cost " + Integer.parseInt(body(hash).split("\\$")[2]));
        System.out.println("  the fixture's demo password matches it: " + d.matches(demoPw, hash) + " · the run's password matches it: " + d.matches(pw, hash));
    }
}
