// Course 10, unit 24 exercise — the solution: build the decoder from the issuer. Discovery gives the key set, and the default validators
// then include the issuer validator — a token whose iss is another address is refused ("The iss claim is not valid").
import org.springframework.security.oauth2.jwt.*;

public class IssuerDecoder {
    static JwtDecoder build(String issuer, String jwkSetUri) {
        return JwtDecoders.fromIssuerLocation(issuer);
    }
}
