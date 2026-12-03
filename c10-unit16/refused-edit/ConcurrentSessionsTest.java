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

/** Course 10, unit 16 - REFUSED ANCHOR EDIT's test (c10-unit16/refused-edit/): one session per user - Asha's second form sign-in expires her first session; Ravi's is untouched. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
class ConcurrentSessionsTest {

    @LocalServerPort int port;

    @Test
    void aSecondSignInExpiresTheFirstSession() throws Exception {
        HttpClient first = signIn("Asha", TestUsers.ASHA);
        assertThat(get(first, "/revenue").statusCode()).isEqualTo(200);
        HttpClient ravi = signIn("Ravi", TestUsers.RAVI);
        HttpClient second = signIn("Asha", TestUsers.ASHA);
        assertThat(get(second, "/revenue").statusCode()).isEqualTo(200);
        HttpResponse<String> old = get(first, "/revenue");
        assertThat(old.body()).contains("This session has been expired");
        assertThat(get(first, "/revenue").statusCode()).isEqualTo(401);
        assertThat(get(ravi, "/v3/api-docs").statusCode()).isEqualTo(200);
    }

    private HttpClient signIn(String user, String password) throws Exception {
        HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(new java.net.CookieManager()).build();
        String page = http.send(HttpRequest.newBuilder(uri("/login")).build(), HttpResponse.BodyHandlers.ofString()).body();
        Matcher m = Pattern.compile("name=\"_csrf\"[^>]*value=\"([A-Za-z0-9_=-]+)\"").matcher(page);
        assertThat(m.find()).isTrue();
        String form = "username=" + user + "&password=" + URLEncoder.encode(password, StandardCharsets.UTF_8) + "&_csrf=" + m.group(1);
        HttpResponse<String> login = http.send(HttpRequest.newBuilder(uri("/login")).header("Content-Type", "application/x-www-form-urlencoded")
                .POST(HttpRequest.BodyPublishers.ofString(form)).build(), HttpResponse.BodyHandlers.ofString());
        assertThat(login.statusCode()).isEqualTo(302);
        assertThat(login.headers().firstValue("Location").orElse("")).doesNotContain("error");
        return http;
    }

    private HttpResponse<String> get(HttpClient http, String path) throws Exception {
        return http.send(HttpRequest.newBuilder(uri(path)).header("Accept", "*/*").build(), HttpResponse.BodyHandlers.ofString());
    }

    private URI uri(String path) { return URI.create("http://127.0.0.1:" + port + path); }
}
