package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import java.time.Instant;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.oauth2.client.authentication.OAuth2AuthenticationToken;
import org.springframework.security.oauth2.client.registration.ClientRegistration;
import org.springframework.security.oauth2.client.registration.ClientRegistrationRepository;
import org.springframework.security.oauth2.client.registration.InMemoryClientRegistrationRepository;
import org.springframework.security.oauth2.core.AuthorizationGrantType;
import org.springframework.security.oauth2.core.oidc.OidcIdToken;
import org.springframework.security.oauth2.core.oidc.user.DefaultOidcUser;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/** Course 10, unit 23: with a registration, TiffinBox's logout signs the user out at the provider too - the 302 goes to the registration's
 *  end_session_endpoint with id_token_hint (the user's ID token) and post_logout_redirect_uri ({baseUrl}/login?logout). No provider is
 *  dialled: the registration is built here with explicit addresses on port 9 (discard) and the end_session_endpoint in its provider
 *  metadata - with issuer-uri Boot would read the provider's discovery document at start (unit 21). The default run: DefaultLogoutTest. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class OidcLogoutTest {

    static final String END_SESSION = "http://127.0.0.1:9/realms/tiffinbox/protocol/openid-connect/logout";

    @TestBean ClientRegistrationRepository registrations;

    static ClientRegistrationRepository registrations() {
        return new InMemoryClientRegistrationRepository(ClientRegistration.withRegistrationId("keycloak").clientId("tiffinbox-web")
                .clientSecret("not-a-real-secret").authorizationGrantType(AuthorizationGrantType.AUTHORIZATION_CODE)
                .redirectUri("{baseUrl}/login/oauth2/code/{registrationId}").scope("openid", "profile", "email")
                .authorizationUri("http://127.0.0.1:9/auth").tokenUri("http://127.0.0.1:9/token").jwkSetUri("http://127.0.0.1:9/certs")
                .userNameAttributeName("preferred_username").providerConfigurationMetadata(Map.of("end_session_endpoint", END_SESSION)).build());
    }

    @Autowired WebApplicationContext ctx;

    @Test
    void logoutGoesThroughTheProvidersEndSessionEndpoint() throws Exception {
        Instant now = Instant.now();
        OidcIdToken id = new OidcIdToken("test-id-token", now, now.plusSeconds(300), Map.of("iss", "http://127.0.0.1:9/realms/tiffinbox",
                "sub", "subject-of-asha", "aud", "tiffinbox-web", "preferred_username", "asha"));
        var asha = new DefaultOidcUser(AuthorityUtils.createAuthorityList("OIDC_USER"), id, "preferred_username");
        var who = new OAuth2AuthenticationToken(asha, asha.getAuthorities(), "keycloak");
        var mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        var r = mvc.perform(post("/logout").accept(MediaType.TEXT_HTML).with(csrf()).with(authentication(who))).andReturn().getResponse();
        assertThat(r.getStatus()).isEqualTo(302);
        String to = r.getHeader("Location");
        assertThat(to).startsWith(END_SESSION + "?");
        assertThat(to).contains("id_token_hint=test-id-token");
        assertThat(to).contains("post_logout_redirect_uri=http://localhost/login?logout");
    }
}
