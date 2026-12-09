package com.tiffinbox.web;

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

/**
 * Course 10, unit 39: security headers - the whole application on H2 in memory over a socket. Every answer carries the two header lines
 * TiffinBoxSecurity's {@code headers(...)} call adds, {@code Content-Security-Policy: frame-ancestors 'none'} and
 * {@code Referrer-Policy: same-origin}, beside the pin's {@code X-Frame-Options: DENY} (kept). Read on Spring Security's sign-in page
 * (anonymous) and on the owner's dashboard (Asha, HTTP Basic). One assertion per header line, each on its own line.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
class SecurityHeadersTest {

    @LocalServerPort int port;

    final HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).build();

    HttpResponse<String> get(String path, String basic) throws Exception {
        HttpRequest.Builder b = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + path)).header("Accept", "text/html");
        if (basic != null) b.header("Authorization", "Basic " + basic);
        return http.send(b.build(), HttpResponse.BodyHandlers.ofString());
    }

    static String basic(String user, String password) {
        return Base64.getEncoder().encodeToString((user + ":" + password).getBytes(StandardCharsets.UTF_8));
    }

    /** Spring Security's sign-in page, anonymous: the three header lines. */
    @Test
    void signInPageCarriesTheHeaderLines() throws Exception {
        HttpResponse<String> r = get("/login", null);
        assertThat(r.statusCode()).as("GET /login").isEqualTo(200);
        assertThat(r.headers().allValues("content-security-policy")).as("GET /login Content-Security-Policy").containsExactly("frame-ancestors 'none'");
        assertThat(r.headers().allValues("referrer-policy")).as("GET /login Referrer-Policy").containsExactly("same-origin");
        assertThat(r.headers().allValues("x-frame-options")).as("GET /login X-Frame-Options").containsExactly("DENY");
    }

    /** The owner's dashboard, Asha over HTTP Basic: the same three header lines. */
    @Test
    void dashboardCarriesTheHeaderLines() throws Exception {
        HttpResponse<String> r = get("/dashboard", basic("Asha", TestUsers.ASHA));
        assertThat(r.statusCode()).as("GET /dashboard as Asha").isEqualTo(200);
        assertThat(r.headers().allValues("content-security-policy")).as("GET /dashboard Content-Security-Policy").containsExactly("frame-ancestors 'none'");
        assertThat(r.headers().allValues("referrer-policy")).as("GET /dashboard Referrer-Policy").containsExactly("same-origin");
        assertThat(r.headers().allValues("x-frame-options")).as("GET /dashboard X-Frame-Options").containsExactly("DENY");
    }
}
