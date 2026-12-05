// Course 10, unit 24 exercise — a WRONG solution, refused by name: setJwtValidator(JwtValidators.createDefault()).
// "Default validators" sounds like "everything": its set is JwtTypeValidator, JwtTimestampValidator, X509CertificateThumbprintValidator —
// no issuer validator — so the other address's token is still accepted.
import org.springframework.security.oauth2.jwt.*;

public class IssuerDecoder {
    static JwtDecoder build(String issuer, String jwkSetUri) {
        NimbusJwtDecoder decoder = NimbusJwtDecoder.withJwkSetUri(jwkSetUri).build();
        decoder.setJwtValidator(JwtValidators.createDefault());
        return decoder;
    }
}
