package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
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
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.test.context.ActiveProfiles;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.utility.DockerImageName;

/**
 * Course 10, unit 19: ONE JVM - one Spring context on the redis-session profile, Redis in a container on 127.0.0.1 with a host
 * port Docker picks (Course 11, unit 02; Course 10's fixed IT port is gone) - Ravi's two sessions ended by one POST while
 * warm, Asha's untouched. What it does NOT show: two JVMs on one store, or the remember-me cookie that survives (c10-unit19's receipts).
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
@ActiveProfiles("redis-session")
@Testcontainers
class SessionsEverywhereIT {

    @Container
    @ServiceConnection(name = "redis")
    static GenericContainer<?> redis = new GenericContainer<>(
            DockerImageName.parse("redis@sha256:7958cfbb9d152f87dadfbc89f1b0b15938f0b81ff8982feb327476f4911935c3").asCompatibleSubstituteFor("redis"))
            .withExposedPorts(6379)
            .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(
                    new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(6379))));

    @LocalServerPort int port;
    private static final Pattern FIELD = Pattern.compile("name=\"_csrf\"[^>]*value=\"([A-Za-z0-9_=-]+)\"");

    @Test
    void endAllEndsEveryOneOfRavisSessionsAndNoOneElses() throws Exception {
        HttpClient ravi1 = signIn("Ravi", TestUsers.RAVI), ravi2 = signIn("Ravi", TestUsers.RAVI), asha = signIn("Asha", TestUsers.ASHA);
        assertThat(get(ravi1).statusCode()).isEqualTo(200);
        assertThat(get(ravi2).statusCode()).isEqualTo(200);
        assertThat(get(asha).statusCode()).isEqualTo(200);
        HttpResponse<String> noToken = ravi1.send(HttpRequest.newBuilder(uri("/account/sessions/end-all")).POST(HttpRequest.BodyPublishers.noBody()).build(),
                HttpResponse.BodyHandlers.ofString());
        assertThat(noToken.statusCode()).isEqualTo(403);
        assertThat(get(ravi1).statusCode()).isEqualTo(200);
        HttpResponse<String> end = ravi1.send(HttpRequest.newBuilder(uri("/account/sessions/end-all")).header("X-CSRF-TOKEN", token(ravi1))
                .POST(HttpRequest.BodyPublishers.noBody()).build(), HttpResponse.BodyHandlers.ofString());
        assertThat(end.statusCode()).isEqualTo(200);
        assertThat(end.body()).isEqualTo("ended 2\n");
        assertThat(get(ravi1).statusCode()).isEqualTo(401);
        assertThat(get(ravi2).statusCode()).isEqualTo(401);
        assertThat(get(asha).statusCode()).isEqualTo(200);
    }

    private HttpClient signIn(String user, String password) throws Exception {
        HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(new java.net.CookieManager()).build();
        String form = "username=" + user + "&password=" + URLEncoder.encode(password, StandardCharsets.UTF_8) + "&_csrf=" + token(http);
        HttpResponse<String> login = http.send(HttpRequest.newBuilder(uri("/login")).header("Content-Type", "application/x-www-form-urlencoded")
                .POST(HttpRequest.BodyPublishers.ofString(form)).build(), HttpResponse.BodyHandlers.ofString());
        assertThat(login.statusCode()).isEqualTo(302);
        assertThat(login.headers().firstValue("Location").orElse("")).doesNotContain("error");
        return http;
    }

    private String token(HttpClient http) throws Exception {
        Matcher m = FIELD.matcher(http.send(HttpRequest.newBuilder(uri("/login")).build(), HttpResponse.BodyHandlers.ofString()).body());
        assertThat(m.find()).isTrue();
        return m.group(1);
    }

    private HttpResponse<String> get(HttpClient http) throws Exception {
        return http.send(HttpRequest.newBuilder(uri("/v3/api-docs")).header("Accept", "*/*").build(), HttpResponse.BodyHandlers.ofString());
    }

    private URI uri(String path) { return URI.create("http://127.0.0.1:" + port + path); }
}
