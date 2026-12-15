package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.CookieManager;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;

/** Course 10, unit 11: the code reaches TiffinBox's in-memory outbox and signs Ravi in once; a disabled user's (Gita's) code is refused. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = {"tiffinbox.shutdown-token=not-the-real-token"})
class OneTimeCodeTest {

    @LocalServerPort int port;
    @Autowired JdbcTemplate jdbc;
    @Autowired PasswordEncoder encoder;
    @Autowired TiffinBoxCodes.TiffinBoxOutbox outbox;

    @Test
    void ravisCodeSignsHimInOnce() throws Exception {
        assertThat(signInByCode("Ravi")).isEqualTo("http://127.0.0.1:" + port + "/");
    }

    @Test
    void aDisabledUsersCodeIsRefused() throws Exception {
        jdbc.update("merge into app_user (username, password_hash, enabled, authority) key (username) values ('Gita', ?, false, 'CUSTOMER')", encoder.encode("unused"));
        assertThat(signInByCode("Gita")).endsWith("/login?error");
    }

    private String signInByCode(String user) throws Exception {
        HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(new CookieManager()).build();
        String csrf = csrf(http, "/login");
        http.send(post("/ott/generate", "username=" + user + "&_csrf=" + csrf), HttpResponse.BodyHandlers.ofString());
        String code = outbox.take(user).orElseThrow();
        HttpClient fresh = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(new CookieManager()).build();
        String csrf2 = csrf(fresh, "/login/ott");
        HttpResponse<String> in = fresh.send(post("/login/ott", "token=" + URLEncoder.encode(code, StandardCharsets.UTF_8) + "&_csrf=" + csrf2), HttpResponse.BodyHandlers.ofString());
        String where = in.headers().firstValue("Location").orElse("");
        if (where.endsWith("/")) {
            HttpResponse<String> again = fresh.send(post("/login/ott", "token=" + URLEncoder.encode(code, StandardCharsets.UTF_8) + "&_csrf=" + csrf(fresh, "/login/ott")), HttpResponse.BodyHandlers.ofString());
            assertThat(again.headers().firstValue("Location").orElse("")).endsWith("/login?error");   // single use
        }
        return where;
    }

    private String csrf(HttpClient http, String page) throws Exception {
        Matcher m = Pattern.compile("name=\"_csrf\"[^>]*value=\"([A-Za-z0-9_=-]+)\"").matcher(http.send(HttpRequest.newBuilder(uri(page)).build(), HttpResponse.BodyHandlers.ofString()).body());
        assertThat(m.find()).isTrue();
        return m.group(1);
    }

    private HttpRequest post(String path, String form) {
        return HttpRequest.newBuilder(uri(path)).header("Content-Type", "application/x-www-form-urlencoded").POST(HttpRequest.BodyPublishers.ofString(form)).build();
    }

    private URI uri(String path) { return URI.create("http://127.0.0.1:" + port + path); }

    @Test
    void aNameFromTheRequestNeverBecomesAFileOrADelivery() throws Exception {   // BLUE C10-S2 (RED #84): the traversal plant
        HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(new CookieManager()).build();
        long before = System.currentTimeMillis() - 2000;
        int size = outbox.size();
        String known = http.send(post("/ott/generate", "username=Ravi&_csrf=" + csrf(http, "/login")), HttpResponse.BodyHandlers.ofString()).headers().firstValue("Location").orElse("");
        outbox.take("Ravi");
        for (String name : new String[]{"../blue-traversal-plant", "../../blue-traversal-plant", "test-outbox/../../blue-traversal-plant", "NoSuchUser"}) {
            HttpResponse<String> r = http.send(post("/ott/generate", "username=" + URLEncoder.encode(name, StandardCharsets.UTF_8) + "&_csrf=" + csrf(http, "/login")), HttpResponse.BodyHandlers.ofString());
            assertThat(r.statusCode()).isEqualTo(302);
            assertThat(r.headers().firstValue("Location").orElse("")).isEqualTo(known);   // same answer: no enumeration
        }
        assertThat(outbox.size()).isEqualTo(size);                                        // nothing delivered
        try (var files = Files.walk(Path.of("").toAbsolutePath().getParent())) {          // the whole reactor folder: no file by that name
            assertThat(files.filter(p -> p.getFileName().toString().startsWith("blue-traversal-plant")).count()).isZero();
        }
        try (var files = Files.walk(Path.of("").toAbsolutePath().getParent())) {          // and no file written during this test outside target/ classes
            assertThat(files.filter(Files::isRegularFile).filter(p -> !p.toString().contains("/target/") && !p.toString().contains("/.git/"))
                    .filter(p -> p.toFile().lastModified() > before).map(Path::toString).toList()).isEmpty();
        }
    }
}
