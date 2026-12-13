package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;

/**
 * Course 10, unit 40: the default run - no profile - stays plain http after application-tls.yaml arrived: GET /login answers over
 * http, and the sign-in's session cookie carries no Secure (a cookie marked Secure would not come back over plain http). The client
 * sends the sign-in page's session cookie back by hand, whatever its attributes, so the assertion reads what the server marked. One
 * assertion per line. The profile "tls" is TlsProfileTest's.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
class DefaultRunPlainTest {

    private static final Pattern FIELD = Pattern.compile("name=\"_csrf\"[^>]*value=\"([A-Za-z0-9_=-]+)\"");

    @LocalServerPort int port;

    final HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).build();

    URI uri(String path) {
        return URI.create("http://127.0.0.1:" + port + path);
    }

    /** No profile: plain http, and the sign-in's session cookie without Secure. */
    @Test
    void defaultRunIsPlainAndItsCookieIsNotSecure() throws Exception {
        HttpResponse<String> page = http.send(HttpRequest.newBuilder(uri("/login")).header("Accept", "text/html").build(), HttpResponse.BodyHandlers.ofString());
        assertThat(page.statusCode()).as("GET http://127.0.0.1:<port>/login").isEqualTo(200);
        Matcher m = FIELD.matcher(page.body());
        String session = page.headers().allValues("set-cookie").stream().filter(c -> c.startsWith("JSESSIONID=")).map(c -> c.split(";", 2)[0]).findFirst().orElse("");
        String form = "username=Asha&password=" + URLEncoder.encode(TestUsers.ASHA, StandardCharsets.UTF_8) + "&_csrf=" + (m.find() ? m.group(1) : "");
        HttpResponse<String> in = http.send(HttpRequest.newBuilder(uri("/login")).POST(HttpRequest.BodyPublishers.ofString(form))
                .header("Content-Type", "application/x-www-form-urlencoded").header("Accept", "text/html").header("Cookie", session).build(),
                HttpResponse.BodyHandlers.ofString());
        assertThat(in.statusCode()).as("POST /login as Asha over plain http").isEqualTo(302);
        String cookie = in.headers().allValues("set-cookie").stream().filter(c -> c.startsWith("JSESSIONID=")).findFirst().orElse("");
        assertThat(cookie).as("the sign-in's JSESSIONID Set-Cookie over plain http").startsWith("JSESSIONID=");
        assertThat(cookie).as("the same Set-Cookie carries no Secure").doesNotContain("Secure");
    }
}
