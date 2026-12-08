package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;

/** Course 10, unit 25: with a key source configured (port 9 - nothing listens, nothing is dialled for these two tokens) the API answers a
 *  bearer token itself: an unsigned token (alg "none") and a malformed one are refused with a Bearer challenge naming invalid_token. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = {
        "tiffinbox.shutdown-token=not-the-real-token", "spring.security.oauth2.resourceserver.jwt.jwk-set-uri=http://127.0.0.1:9/certs"})
class ResourceServerJwtTest {
    @LocalServerPort int port;

    private java.net.http.HttpResponse<String> api(String bearer) throws Exception {
        var http = java.net.http.HttpClient.newBuilder().followRedirects(java.net.http.HttpClient.Redirect.NEVER).build();
        return http.send(java.net.http.HttpRequest.newBuilder(java.net.URI.create("http://127.0.0.1:" + port + "/api/v1/customers"))
                .header("Accept", "application/json").header("Authorization", "Bearer " + bearer).build(),
                java.net.http.HttpResponse.BodyHandlers.ofString());
    }

    private static String b64(String json) {
        return java.util.Base64.getUrlEncoder().withoutPadding().encodeToString(json.getBytes(java.nio.charset.StandardCharsets.UTF_8));
    }

    @Test
    void anUnsignedTokenIsRefused() throws Exception {
        var r = api(b64("{\"alg\":\"none\"}") + "." + b64("{\"sub\":\"asha\"}") + ".");
        assertThat(r.statusCode()).isEqualTo(401);
        assertThat(r.headers().firstValue("WWW-Authenticate").orElse("")).startsWith("Bearer").contains("invalid_token");
    }

    @Test
    void aMalformedTokenIsRefused() throws Exception {
        var r = api("not-a-jwt");
        assertThat(r.statusCode()).isEqualTo(401);
        assertThat(r.headers().firstValue("WWW-Authenticate").orElse("")).startsWith("Bearer").contains("invalid_token");
    }
}
