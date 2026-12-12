package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.security.oauth2.client.autoconfigure.OAuth2ClientProperties;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Configuration;
import org.springframework.test.context.ActiveProfiles;

/** Course 10, unit 21: the profile "oauth2" as application-oauth2.yaml writes it - every value asserted here is read from that file (the
 *  profile active), none is set by this test. Only Spring Boot's OAuth2 client properties are bound: TiffinBox's context and the
 *  registrations are NOT built, because Boot reads a set issuer-uri's discovery document when it builds them - nothing is dialled here. */
@SpringBootTest(classes = OAuth2ProfileYamlTest.Bind.class, webEnvironment = SpringBootTest.WebEnvironment.NONE)
@ActiveProfiles("oauth2")
class OAuth2ProfileYamlTest {
    @Configuration(proxyBeanMethods = false)
    @EnableConfigurationProperties(OAuth2ClientProperties.class)
    static class Bind { }

    @Autowired OAuth2ClientProperties properties;

    @Test
    void theProfileRegistersKeycloakAsTheFileSays() {
        assertThat(properties.getRegistration()).containsOnlyKeys("keycloak");
        var keycloak = properties.getRegistration().get("keycloak");
        assertThat(keycloak.getClientId()).isEqualTo("tiffinbox-web");
        assertThat(keycloak.getClientName()).isEqualTo("Keycloak (local)");   // Course 10, unit 22: the login page's link text
        assertThat(keycloak.getScope()).containsExactlyInAnyOrder("openid", "profile", "email");
        assertThat(properties.getProvider()).containsOnlyKeys("keycloak");
        assertThat(properties.getProvider().get("keycloak").getUserNameAttribute()).isEqualTo("preferred_username");
        assertThat(properties.getProvider().get("keycloak").getIssuerUri()).isEqualTo("http://127.0.0.1:18885/realms/tiffinbox");
    }
}
