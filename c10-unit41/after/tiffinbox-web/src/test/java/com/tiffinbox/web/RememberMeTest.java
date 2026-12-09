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

/** Course 10, unit 09: a form sign-in with remember-me sets the cookie; the cookie alone signs Asha in; a changed one does not. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
class RememberMeTest {

    @LocalServerPort int port;

    @Test
    void theCookieAloneSignsAshaIn() throws Exception {
        HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(new java.net.CookieManager()).build();
        String page = http.send(HttpRequest.newBuilder(uri("/login")).build(), HttpResponse.BodyHandlers.ofString()).body();
        Matcher m = Pattern.compile("name=\"_csrf\"[^>]*value=\"([A-Za-z0-9_=-]+)\"").matcher(page);
        assertThat(m.find()).isTrue();
        String form = "username=Asha&password=" + URLEncoder.encode(TestUsers.ASHA, StandardCharsets.UTF_8) + "&remember-me=on&_csrf=" + m.group(1);
        HttpResponse<String> login = http.send(HttpRequest.newBuilder(uri("/login")).header("Content-Type", "application/x-www-form-urlencoded")
                .POST(HttpRequest.BodyPublishers.ofString(form)).build(), HttpResponse.BodyHandlers.ofString());
        assertThat(login.statusCode()).isEqualTo(302);
        String cookie = login.headers().allValues("Set-Cookie").stream().filter(c -> c.startsWith("remember-me=")).findFirst().orElseThrow();
        String value = cookie.substring("remember-me=".length(), cookie.indexOf(';'));
        HttpClient fresh = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).build();
        HttpResponse<String> alone = fresh.send(HttpRequest.newBuilder(uri("/revenue")).header("Cookie", "remember-me=" + value).build(), HttpResponse.BodyHandlers.ofString());
        assertThat(alone.statusCode()).isEqualTo(200);
        // BLUE C10-S2 (RED #92): change ONE hex character of the SIGNATURE field (username, expiry, algorithm untouched), re-encode
        String decoded = new String(java.util.Base64.getDecoder().decode(value), StandardCharsets.UTF_8);
        String[] f = decoded.split(":");
        assertThat(f).hasSize(4);
        assertThat(f[0]).isEqualTo("Asha");
        assertThat(f[3]).matches("[0-9a-f]{64}");
        String sig = f[3].substring(0, 63) + (f[3].charAt(63) == '0' ? '1' : '0');
        String forgedValue = java.util.Base64.getEncoder().withoutPadding().encodeToString((f[0] + ":" + f[1] + ":" + f[2] + ":" + sig).getBytes(StandardCharsets.UTF_8));
        assertThat(new String(java.util.Base64.getDecoder().decode(forgedValue), StandardCharsets.UTF_8).split(":")[0]).isEqualTo("Asha");
        HttpResponse<String> forged = fresh.send(HttpRequest.newBuilder(uri("/revenue")).header("Cookie", "remember-me=" + forgedValue).build(), HttpResponse.BodyHandlers.ofString());
        assertThat(forged.statusCode()).isEqualTo(401);
    }

    private URI uri(String path) { return URI.create("http://127.0.0.1:" + port + path); }
}
