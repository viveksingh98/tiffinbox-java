package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.ApplicationContext;

/** Course 10, unit 21: the default run has no registration - no ClientRegistrationRepository, and "Sign in with" is only an address that
 *  needs signing in (302 to /login, never to a provider). This test CANNOT tell the unit's edit from the anchor before it (the anchor also
 *  answers 302 /login - every request needs sign-in); it exists to refuse oauth2Login() called unconditionally, which stops the default
 *  context from starting (no ClientRegistrationRepository). */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
class NoOAuth2ClientByDefaultTest {
    @Autowired ApplicationContext context;
    @LocalServerPort int port;

    @Test
    void theDefaultRunHasNoProvider() throws Exception {
        assertThat(context.getBeanNamesForType(org.springframework.security.oauth2.client.registration.ClientRegistrationRepository.class)).isEmpty();
        var http = java.net.http.HttpClient.newBuilder().followRedirects(java.net.http.HttpClient.Redirect.NEVER).build();
        var r = http.send(java.net.http.HttpRequest.newBuilder(java.net.URI.create("http://127.0.0.1:" + port + "/oauth2/authorization/keycloak"))
                .header("Accept", "text/html").build(), java.net.http.HttpResponse.BodyHandlers.discarding());
        assertThat(r.statusCode()).isEqualTo(302);
        assertThat(r.headers().firstValue("Location").orElse("")).endsWith("/login");
    }
}
