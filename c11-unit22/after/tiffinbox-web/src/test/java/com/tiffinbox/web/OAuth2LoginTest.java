package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;

/** Course 10, unit 21: with a registration, "Sign in with" sends the browser to the provider - PKCE (S256) and a nonce on the address, the
 *  provider never dialled (explicit endpoints, no issuer-uri: nothing is read at start; port 9 is discard). */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = {
        "tiffinbox.shutdown-token=not-the-real-token",
        "spring.security.oauth2.client.registration.keycloak.client-id=tiffinbox-web",
        "spring.security.oauth2.client.registration.keycloak.client-secret=not-a-real-secret",
        "spring.security.oauth2.client.registration.keycloak.scope=openid,profile,email",
        "spring.security.oauth2.client.registration.keycloak.authorization-grant-type=authorization_code",
        "spring.security.oauth2.client.registration.keycloak.redirect-uri={baseUrl}/login/oauth2/code/{registrationId}",
        "spring.security.oauth2.client.provider.keycloak.authorization-uri=http://127.0.0.1:9/auth",
        "spring.security.oauth2.client.provider.keycloak.token-uri=http://127.0.0.1:9/token",
        "spring.security.oauth2.client.provider.keycloak.jwk-set-uri=http://127.0.0.1:9/certs",
        "spring.security.oauth2.client.provider.keycloak.user-name-attribute=preferred_username"})
class OAuth2LoginTest {
    @LocalServerPort int port;

    @Test
    void signInWithTheProviderCarriesPkceAndANonce() throws Exception {
        var http = java.net.http.HttpClient.newBuilder().followRedirects(java.net.http.HttpClient.Redirect.NEVER).build();
        var r = http.send(java.net.http.HttpRequest.newBuilder(java.net.URI.create("http://127.0.0.1:" + port + "/oauth2/authorization/keycloak"))
                .header("Accept", "text/html").build(), java.net.http.HttpResponse.BodyHandlers.discarding());
        assertThat(r.statusCode()).isEqualTo(302);
        String to = r.headers().firstValue("Location").orElse("");
        assertThat(to).startsWith("http://127.0.0.1:9/auth?").contains("response_type=code", "client_id=tiffinbox-web",
                "code_challenge_method=S256", "code_challenge=", "nonce=", "state=", "/login/oauth2/code/keycloak");
        var page = http.send(java.net.http.HttpRequest.newBuilder(java.net.URI.create("http://127.0.0.1:" + port + "/login"))
                .header("Accept", "text/html").build(), java.net.http.HttpResponse.BodyHandlers.ofString());
        assertThat(page.body()).contains("href=\"/oauth2/authorization/keycloak\"");
    }
}
