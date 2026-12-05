// Course 10, unit 24 exercise — the broken file. A decoder built from the key set alone: it checks the signature, the time and the type,
// and NO issuer — a token whose iss is another address is accepted.
import org.springframework.security.oauth2.jwt.*;

public class IssuerDecoder {
    static JwtDecoder build(String issuer, String jwkSetUri) {
        return NimbusJwtDecoder.withJwkSetUri(jwkSetUri).build();
    }
}
