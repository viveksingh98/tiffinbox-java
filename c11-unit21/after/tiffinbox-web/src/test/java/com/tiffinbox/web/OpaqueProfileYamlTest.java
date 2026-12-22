package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.security.oauth2.server.resource.autoconfigure.OAuth2ResourceServerProperties;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Configuration;
import org.springframework.test.context.ActiveProfiles;

/** Course 10, unit 26: the profile "opaque" as application-opaque.yaml writes it - every value asserted here is read from that file (the
 *  profile active), none is set by this test; the client secret is NOT in the file (the config tree holds it). Only Spring Boot's
 *  resource-server properties are bound: no introspector is built and nothing is dialled. */
@SpringBootTest(classes = OpaqueProfileYamlTest.Bind.class, webEnvironment = SpringBootTest.WebEnvironment.NONE)
@ActiveProfiles("opaque")
class OpaqueProfileYamlTest {
    @Configuration(proxyBeanMethods = false)
    @EnableConfigurationProperties(OAuth2ResourceServerProperties.class)
    static class Bind { }

    @Autowired OAuth2ResourceServerProperties properties;

    @Test
    void theProfileNamesTheLocalProvidersIntrospectionEndpoint() {
        assertThat(properties.getOpaquetoken().getIntrospectionUri())
                .isEqualTo("http://127.0.0.1:18885/realms/tiffinbox/protocol/openid-connect/token/introspect");
        assertThat(properties.getOpaquetoken().getClientId()).isEqualTo("tiffinbox-rs");
        assertThat(properties.getOpaquetoken().getClientSecret()).isNull();
        assertThat(properties.getJwt().getIssuerUri()).isNull();
    }
}
