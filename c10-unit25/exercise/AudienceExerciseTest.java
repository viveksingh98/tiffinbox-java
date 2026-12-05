package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

/** Course 10, unit 25 exercise (the check's test, copied into a copy of after/ by check.sh — never part of the anchor): the profile
 *  "resource-server" as the learner's files write it; only the KEY SOURCE is the test's own (jwk-set-uri -> an in-test key set on a free
 *  port; the yaml's issuer-uri stays and is checked). Two tokens signed by that key, one thing changed: aud [account] (minted for someone
 *  else's API) and aud [tiffinbox-api, account] (TiffinBox's own); both carry scope "profile email". */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
@ActiveProfiles("resource-server")
class AudienceExerciseTest {
    static final com.nimbusds.jose.jwk.RSAKey KEY;
    static final com.sun.net.httpserver.HttpServer KEYS;
    static {
        try {
            KEY = new com.nimbusds.jose.jwk.gen.RSAKeyGenerator(2048).keyID("exercise").generate();
            KEYS = com.sun.net.httpserver.HttpServer.create(new java.net.InetSocketAddress("127.0.0.1", 0), 0);
            byte[] body = new com.nimbusds.jose.jwk.JWKSet(KEY.toPublicJWK()).toString().getBytes(java.nio.charset.StandardCharsets.UTF_8);
            KEYS.createContext("/certs", x -> { x.getResponseHeaders().add("Content-Type", "application/json"); x.sendResponseHeaders(200, body.length); x.getResponseBody().write(body); x.close(); });
            KEYS.start();
        } catch (Exception e) { throw new IllegalStateException(e); }
    }
    @DynamicPropertySource
    static void keySource(DynamicPropertyRegistry r) {
        r.add("spring.security.oauth2.resourceserver.jwt.jwk-set-uri", () -> "http://127.0.0.1:" + KEYS.getAddress().getPort() + "/certs");
    }
    @LocalServerPort int port;
    @org.springframework.beans.factory.annotation.Value("${spring.security.oauth2.resourceserver.jwt.issuer-uri}") String issuer;

    private String token(String... aud) throws Exception {
        var now = java.time.Instant.now();
        var claims = new com.nimbusds.jwt.JWTClaimsSet.Builder().issuer(issuer).subject("exercise-client").audience(java.util.List.of(aud))
                .claim("scope", "profile email").issueTime(java.util.Date.from(now)).expirationTime(java.util.Date.from(now.plusSeconds(300))).build();
        var jwt = new com.nimbusds.jwt.SignedJWT(new com.nimbusds.jose.JWSHeader.Builder(com.nimbusds.jose.JWSAlgorithm.RS256).keyID(KEY.getKeyID()).build(), claims);
        jwt.sign(new com.nimbusds.jose.crypto.RSASSASigner(KEY));
        return jwt.serialize();
    }
    private int api(String bearer) throws Exception {
        var http = java.net.http.HttpClient.newBuilder().followRedirects(java.net.http.HttpClient.Redirect.NEVER).build();
        return http.send(java.net.http.HttpRequest.newBuilder(java.net.URI.create("http://127.0.0.1:" + port + "/api/v1/customers"))
                .header("Accept", "application/json").header("Authorization", "Bearer " + bearer).build(),
                java.net.http.HttpResponse.BodyHandlers.discarding()).statusCode();
    }

    @Test
    void aTokenForSomeoneElsesApiIsRefused() throws Exception {
        assertThat(api(token("account"))).as("a token minted for another API (aud [account])").isEqualTo(401);
    }

    @Test
    void tiffinBoxsOwnTokenIsAccepted() throws Exception {
        assertThat(api(token("tiffinbox-api", "account"))).as("TiffinBox's own token (aud [tiffinbox-api, account])").isEqualTo(200);
    }
}
