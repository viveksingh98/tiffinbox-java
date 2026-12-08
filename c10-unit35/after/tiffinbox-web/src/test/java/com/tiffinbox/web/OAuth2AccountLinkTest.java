package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.authentication;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import com.tiffinbox.AppUserRepository;
import java.time.Instant;
import java.util.Map;
import java.util.Set;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.oauth2.client.authentication.OAuth2AuthenticationToken;
import org.springframework.security.oauth2.client.oidc.userinfo.OidcUserRequest;
import org.springframework.security.oauth2.client.registration.ClientRegistration;
import org.springframework.security.oauth2.client.userinfo.OAuth2UserService;
import org.springframework.security.oauth2.core.AuthorizationGrantType;
import org.springframework.security.oauth2.core.OAuth2AccessToken;
import org.springframework.security.oauth2.core.oidc.OidcIdToken;
import org.springframework.security.oauth2.core.oidc.user.OidcUser;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/** Course 10, unit 22: the provider's user linked to TiffinBox's own. The OIDC user service Spring Security's oauth2Login() takes from the
 *  context (TiffinBox's bean) is handed what the provider would hand it - an ID token naming the user - and the user it returns asks for the
 *  owner's dashboard. No provider is dialled: the registration below has no userinfo address, so the service reads the ID token only. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class OAuth2AccountLinkTest {

    @Autowired WebApplicationContext ctx;
    @Autowired OAuth2UserService<OidcUserRequest, OidcUser> oidcUsers;
    @Autowired AppUserRepository users;

    @Test
    void theRowIsAshaAndTheKeyIsComparedAsWritten() {   // the case rule's measurement on H2 + V8: the provider's 'asha' is not the key 'Asha'
        assertThat(users.findById("asha")).isEmpty();
        assertThat(users.findById("Asha")).isPresent();
        assertThat(users.findByUsernameIgnoreCase("asha")).map(u -> u.getUsername()).hasValue("Asha");
    }

    @Test
    void theProvidersAshaOpensTheOwnersDashboard() throws Exception {
        OidcUser asha = signIn("asha");
        assertThat(dashboard(asha)).isEqualTo(200);
        assertThat(names(asha)).contains("OWNER", "OIDC_USER");
    }

    @Test
    void aProviderUserWithNoRowIsNotAnOwner() throws Exception {
        OidcUser kiran = signIn("kiran");
        assertThat(dashboard(kiran)).isEqualTo(403);
        assertThat(names(kiran)).contains("OIDC_USER").doesNotContain("OWNER");
    }

    private OidcUser signIn(String preferredUsername) {
        ClientRegistration keycloak = ClientRegistration.withRegistrationId("keycloak").clientId("tiffinbox-web").clientSecret("not-a-real-secret")
                .authorizationGrantType(AuthorizationGrantType.AUTHORIZATION_CODE).redirectUri("{baseUrl}/login/oauth2/code/{registrationId}")
                .scope("openid", "profile", "email").authorizationUri("http://127.0.0.1:9/auth").tokenUri("http://127.0.0.1:9/token")
                .jwkSetUri("http://127.0.0.1:9/certs").userNameAttributeName("preferred_username").build();
        Instant now = Instant.now();
        OidcIdToken id = new OidcIdToken("not-a-real-token", now, now.plusSeconds(300), Map.of("iss", "http://127.0.0.1:9/realms/tiffinbox",
                "sub", "subject-of-" + preferredUsername, "aud", "tiffinbox-web", "preferred_username", preferredUsername));
        OAuth2AccessToken access = new OAuth2AccessToken(OAuth2AccessToken.TokenType.BEARER, "not-a-real-token", now, now.plusSeconds(300),
                Set.of("openid", "profile", "email"));
        return oidcUsers.loadUser(new OidcUserRequest(keycloak, access, id));
    }

    private static Set<String> names(OidcUser user) {
        return user.getAuthorities().stream().map(GrantedAuthority::getAuthority).collect(java.util.stream.Collectors.toSet());
    }

    private int dashboard(OidcUser user) throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        var who = new OAuth2AuthenticationToken(user, user.getAuthorities(), "keycloak");
        return mvc.perform(get("/dashboard").accept(MediaType.TEXT_HTML).with(authentication(who))).andReturn().getResponse().getStatus();
    }
}
