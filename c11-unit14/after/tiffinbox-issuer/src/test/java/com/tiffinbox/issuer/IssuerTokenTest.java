package com.tiffinbox.issuer;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.Base64;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;

/** Course 10, unit 27: the issuer answers tiffinbox-batch's client_credentials request with a token (200), and a wrong secret with 401.
 *  The secret here is a test value set as a property for this test only; the shipped yaml has no secret. */
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT, properties = IssuerTokenTest.SECRET_PROPERTY + "={noop}" + IssuerTokenTest.TEST_VALUE)
class IssuerTokenTest {
    static final String SECRET_PROPERTY = "spring.security.oauth2.authorizationserver.client.batch.registration.client-secret";
    static final String TEST_VALUE = "test-only-not-a-secret";

    @LocalServerPort
    int port;

    private int token(String secret) throws Exception {
        String basic = Base64.getEncoder().encodeToString(("tiffinbox-batch:" + secret).getBytes(StandardCharsets.UTF_8));
        HttpRequest request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + "/oauth2/token"))
                .header("Authorization", "Basic " + basic)
                .header("Content-Type", "application/x-www-form-urlencoded")
                .POST(HttpRequest.BodyPublishers.ofString("grant_type=client_credentials&scope=orders.read"))
                .build();
        return HttpClient.newHttpClient().send(request, HttpResponse.BodyHandlers.discarding()).statusCode();
    }

    @Test
    void aClientGetsAToken() throws Exception {
        assertThat(token(TEST_VALUE)).isEqualTo(200);
    }

    @Test
    void aWrongSecretIsRefused() throws Exception {
        assertThat(token("wrong")).isEqualTo(401);
    }
}
