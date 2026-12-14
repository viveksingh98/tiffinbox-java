package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.CookieManager;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.UUID;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Course 10, unit 36: CSRF, the attack and the defence - the whole application on H2 in memory over a socket, signed in on the FORM
 * the way a browser is (a cookie jar, no Basic header). The session cookie the sign-in sets carries SameSite=Lax
 * (server.servlet.session.cookie.same-site, application.yaml); a form post shaped like another site's - the four fields, Asha's
 * cookie, an Origin of another site, no _csrf - is refused 403 and adds no row; the same post with the add-customer page's hidden
 * _csrf is redirected to the dashboard and adds it. The witness is the row read back with JdbcTemplate, by a fresh name.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
class CsrfSameSiteTest {

    private static final Pattern FIELD = Pattern.compile("name=\"_csrf\"[^>]*value=\"([A-Za-z0-9_=-]+)\"");

    @LocalServerPort int port;
    @Autowired JdbcTemplate jdbc;

    final HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(new CookieManager()).build();

    URI uri(String path) {
        return URI.create("http://127.0.0.1:" + port + path);
    }

    static String form(String... kv) {
        StringBuilder s = new StringBuilder();
        for (int i = 0; i < kv.length; i += 2) {
            if (s.length() > 0) s.append('&');
            s.append(URLEncoder.encode(kv[i], StandardCharsets.UTF_8)).append('=').append(URLEncoder.encode(kv[i + 1], StandardCharsets.UTF_8));
        }
        return s.toString();
    }

    /** The page's hidden _csrf, or "" where the page carries none (then the post that sends it is the assertion that decides). */
    String tokenOf(String path) throws Exception {
        String page = http.send(HttpRequest.newBuilder(uri(path)).header("Accept", "text/html").build(), HttpResponse.BodyHandlers.ofString()).body();
        Matcher m = FIELD.matcher(page);
        return m.find() ? m.group(1) : "";
    }

    HttpResponse<String> post(String path, String body, String origin) throws Exception {
        HttpRequest.Builder b = HttpRequest.newBuilder(uri(path)).POST(HttpRequest.BodyPublishers.ofString(body))
                .header("Content-Type", "application/x-www-form-urlencoded").header("Accept", "text/html");
        if (origin != null) b.header("Origin", origin);
        return http.send(b.build(), HttpResponse.BodyHandlers.ofString());
    }

    HttpResponse<String> signIn() throws Exception {
        return post("/login", form("username", "Asha", "password", TestUsers.ASHA, "_csrf", tokenOf("/login")), null);
    }

    int customersNamed(String name) {
        return jdbc.queryForObject("SELECT COUNT(*) FROM customer WHERE name = ?", Integer.class, name);
    }

    static String fresh() {
        return "u36-" + UUID.randomUUID().toString().substring(0, 8);
    }

    /** The sign-in's session cookie: JSESSIONID=...; Path=/; HttpOnly; SameSite=Lax. */
    @Test
    void sessionCookieIsSameSiteLax() throws Exception {
        HttpResponse<String> in = signIn();
        assertThat(in.statusCode()).as("POST /login as Asha").isEqualTo(302);
        String cookie = in.headers().allValues("set-cookie").stream().filter(c -> c.startsWith("JSESSIONID=")).findFirst().orElse("");
        assertThat(cookie).as("the sign-in's JSESSIONID Set-Cookie").contains("SameSite=Lax");
    }

    /** A form post shaped like another site's (no _csrf) is refused and adds no row; with the page's _csrf it adds the row. */
    @Test
    void forgedFormPostIsRefused() throws Exception {
        assertThat(signIn().statusCode()).as("POST /login as Asha").isEqualTo(302);
        String forged = fresh();
        HttpResponse<String> f = post("/customers", form("name", forged, "mealsPerDay", "2", "pricePerMeal", "1", "mealType", "VEG"), "http://127.0.0.1:1");
        assertThat(f.statusCode()).as("the forged POST /customers, no _csrf").isEqualTo(403);
        assertThat(customersNamed(forged)).as("rows named like the forged post").isZero();
        String real = fresh();
        HttpResponse<String> ok = post("/customers",
                form("name", real, "mealsPerDay", "2", "pricePerMeal", "1", "mealType", "VEG", "_csrf", tokenOf("/customers/new")), null);
        assertThat(ok.statusCode()).as("the same post with the page's _csrf").isEqualTo(302);
        assertThat(ok.headers().firstValue("location").orElse("")).as("its Location").endsWith("/dashboard");
        assertThat(customersNamed(real)).as("rows named like the page's post").isEqualTo(1);
    }
}
