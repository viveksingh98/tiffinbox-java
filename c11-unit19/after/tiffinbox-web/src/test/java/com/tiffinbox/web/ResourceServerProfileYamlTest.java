package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.security.oauth2.server.resource.autoconfigure.OAuth2ResourceServerProperties;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Configuration;
import org.springframework.test.context.ActiveProfiles;

/** Course 10, unit 25: the profile "resource-server" as application-resource-server.yaml writes it - every value asserted here is read from
 *  that file (the profile active), none is set by this test. Only Spring Boot's resource-server properties are bound: no JwtDecoder is
 *  built and nothing is dialled. */
@SpringBootTest(classes = ResourceServerProfileYamlTest.Bind.class, webEnvironment = SpringBootTest.WebEnvironment.NONE)
@ActiveProfiles("resource-server")
class ResourceServerProfileYamlTest {
    @Configuration(proxyBeanMethods = false)
    @EnableConfigurationProperties(OAuth2ResourceServerProperties.class)
    static class Bind { }

    @Autowired OAuth2ResourceServerProperties properties;

    @Test
    void theProfileNamesTheLocalProvidersIssuer() {
        assertThat(properties.getJwt().getIssuerUri()).isEqualTo("http://127.0.0.1:18885/realms/tiffinbox");
        assertThat(properties.getJwt().getJwkSetUri()).isNull();
        assertThat(properties.getOpaquetoken().getIntrospectionUri()).isNull();
    }
}
