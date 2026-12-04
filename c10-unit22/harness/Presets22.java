import org.springframework.security.config.oauth2.client.CommonOAuth2Provider;
import org.springframework.security.oauth2.client.registration.ClientRegistration;
import org.springframework.security.oauth2.core.AuthorizationGrantType;

/** c10-unit22/harness/Presets22.java — Spring Security 7.1.3's CommonOAuth2Provider presets read off the pin's jars (the probe's Preset.java +
 *  Plain.java in one file). Builds registrations in memory and prints them; it opens no connection (run with a dead SOCKS proxy, receipts.sh). */
public class Presets22 {
  public static void main(String[] a) {
    for (CommonOAuth2Provider p : CommonOAuth2Provider.values()) {
      try {
        var r = p.getBuilder(p.name().toLowerCase()).clientId("<client-id>").clientSecret("<client-secret>").build();
        var d = r.getProviderDetails();
        System.out.println(p.name() + ": authorization=" + d.getAuthorizationUri() + " token=" + d.getTokenUri() + " userInfo=" + d.getUserInfoEndpoint().getUri()
          + " jwkSet=" + d.getJwkSetUri() + " issuer=" + d.getIssuerUri() + " scopes=" + r.getScopes() + " userNameAttribute=" + d.getUserInfoEndpoint().getUserNameAttributeName()
          + " clientAuth=" + r.getClientAuthenticationMethod().getValue() + " grant=" + r.getAuthorizationGrantType().getValue() + " redirect=" + r.getRedirectUri()
          + " requireProofKey=" + r.getClientSettings().isRequireProofKey());
      } catch (IllegalArgumentException e) {
        System.out.println(p.name() + ": build() without a domain -> " + e.getClass().getSimpleName() + ": " + e.getMessage());
      }
    }
    var o = CommonOAuth2Provider.OKTA.getBuilder("okta").clientId("<client-id>").clientSecret("<client-secret>")
      .authorizationUri("https://<your-domain>/oauth2/v1/authorize").tokenUri("https://<your-domain>/oauth2/v1/token").build();
    System.out.println("OKTA with your domain's endpoints: scopes=" + o.getScopes() + " userNameAttribute=" + o.getProviderDetails().getUserInfoEndpoint().getUserNameAttributeName()
      + " clientAuth=" + o.getClientAuthenticationMethod().getValue() + " requireProofKey=" + o.getClientSettings().isRequireProofKey());
    var r = ClientRegistration.withRegistrationId("keycloak").clientId("tiffinbox-web").clientSecret("<client-secret>")
      .authorizationGrantType(AuthorizationGrantType.AUTHORIZATION_CODE).redirectUri("{baseUrl}/login/oauth2/code/{registrationId}")
      .authorizationUri("http://127.0.0.1:21619/a").tokenUri("http://127.0.0.1:21619/t").build();
    System.out.println("a plain ClientRegistration (no preset): clientAuth=" + r.getClientAuthenticationMethod().getValue() + " requireProofKey=" + r.getClientSettings().isRequireProofKey());
    System.out.println("presets: " + CommonOAuth2Provider.values().length);
  }
}
