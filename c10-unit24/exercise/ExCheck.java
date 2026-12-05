// c10-unit24/exercise/ExCheck.java — the behavioural half of check.sh: the learner's IssuerDecoder.build(issuer, jwks) over two tokens from
// the run's Keycloak — the genuine one (iss = the issuer) and the same client's token asked by localhost (iss = another address, the same key).
// Prints the two verdicts (class + message; no token value) and exits 0 only when the genuine one is ACCEPTED and the other REFUSED on iss.
import java.nio.file.*;
import org.springframework.security.oauth2.jwt.*;

public class ExCheck {
    public static void main(String[] a) throws Exception {
        JwtDecoder d = IssuerDecoder.build(a[0], a[1]);
        String g = verdict(d, Files.readString(Path.of(a[2])).strip());
        String o = verdict(d, Files.readString(Path.of(a[3])).strip());
        System.out.println("genuine -> " + g + " · other-iss -> " + o);
        System.exit(g.equals("ACCEPTED") && o.startsWith("REFUSED") && o.contains("iss claim") ? 0 : 1);
    }
    static String verdict(JwtDecoder d, String t) {
        try { d.decode(t); return "ACCEPTED"; }
        catch (Exception e) { return "REFUSED " + e.getClass().getSimpleName() + ": " + e.getMessage(); }
    }
}
