package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.ApplicationContext;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

/** Course 10, unit 26: with an introspection endpoint configured (and no JwtDecoder) the API asks it about every bearer token. The endpoint
 *  is this test's own (the JDK's HttpServer on 127.0.0.1, a random port): it answers active true for one string and active false for every
 *  other, and counts the questions. No provider, no network beyond the loopback. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = {
        "tiffinbox.shutdown-token=not-the-real-token", "spring.security.oauth2.resourceserver.opaquetoken.client-id=test-introspector",
        "spring.security.oauth2.resourceserver.opaquetoken.client-secret=not-a-secret"})
class ResourceServerOpaqueTest {
    static final java.util.concurrent.atomic.AtomicInteger ASKED = new java.util.concurrent.atomic.AtomicInteger();
    static com.sun.net.httpserver.HttpServer endpoint;

    @DynamicPropertySource
    static void introspection(DynamicPropertyRegistry r) throws Exception {
        endpoint = com.sun.net.httpserver.HttpServer.create(new java.net.InetSocketAddress("127.0.0.1", 0), 0);
        endpoint.createContext("/introspect", x -> {
            String form = new String(x.getRequestBody().readAllBytes(), java.nio.charset.StandardCharsets.UTF_8);
            ASKED.incrementAndGet();
            byte[] body = (form.contains("token=an-active-token") ? "{\"active\":true,\"sub\":\"tiffinbox-batch\",\"scope\":\"profile\"}"
                    : "{\"active\":false}").getBytes(java.nio.charset.StandardCharsets.UTF_8);
            x.getResponseHeaders().add("Content-Type", "application/json");
            x.sendResponseHeaders(200, body.length);
            x.getResponseBody().write(body);
            x.close();
        });
        endpoint.start();
        r.add("spring.security.oauth2.resourceserver.opaquetoken.introspection-uri",
                () -> "http://127.0.0.1:" + endpoint.getAddress().getPort() + "/introspect");
    }

    @AfterAll
    static void stop() { endpoint.stop(0); }

    @Autowired ApplicationContext context;
    @LocalServerPort int port;

    private java.net.http.HttpResponse<String> api(String bearer) throws Exception {
        var http = java.net.http.HttpClient.newBuilder().followRedirects(java.net.http.HttpClient.Redirect.NEVER).build();
        return http.send(java.net.http.HttpRequest.newBuilder(java.net.URI.create("http://127.0.0.1:" + port + "/api/v1/customers"))
                .header("Accept", "application/json").header("Authorization", "Bearer " + bearer).build(),
                java.net.http.HttpResponse.BodyHandlers.ofString());
    }

    @Test
    void anInactiveTokenIsRefused() throws Exception {
        int before = ASKED.get();
        var r = api("an-inactive-token");
        assertThat(r.statusCode()).isEqualTo(401);
        assertThat(r.headers().firstValue("WWW-Authenticate").orElse("")).startsWith("Bearer").contains("Provided token isn't active");
        assertThat(ASKED.get() - before).isEqualTo(1);
    }

    @Test
    void anActiveTokenIsAnsweredAndEveryRequestAsks() throws Exception {
        assertThat(context.getBeanNamesForType(org.springframework.security.oauth2.jwt.JwtDecoder.class)).isEmpty();
        int before = ASKED.get();
        assertThat(api("an-active-token").statusCode()).isEqualTo(200);
        assertThat(api("an-active-token").statusCode()).isEqualTo(200);
        assertThat(ASKED.get() - before).isEqualTo(2);
    }
}
