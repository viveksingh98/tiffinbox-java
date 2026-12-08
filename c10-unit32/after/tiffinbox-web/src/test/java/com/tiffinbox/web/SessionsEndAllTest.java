package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;

/**
 * Course 10, unit 19: the end-all route on the DEFAULT run (Tomcat's sessions, no indexed store) - signed in, with the
 * CSRF token: 409, a problem detail of type TiffinBoxSessions.SESSION_STORE_NOT_INDEXED; signed in WITHOUT the token: 403 (CSRF stays on).
 * What it does NOT catch: the 200 path on an indexed store (SessionsEverywhereIT, one JVM, Redis in a container); two JVMs (c10-unit19's receipts).
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
class SessionsEndAllTest {

    @LocalServerPort int port;

    @Test
    void withoutAnIndexedStoreTheRouteAnswersItsOwnProblem() throws Exception {
        SignedIn ravi = new SignedIn(port, "Ravi", TestUsers.RAVI);
        HttpResponse<String> r = ravi.send(HttpRequest.newBuilder(ravi.uri("/account/sessions/end-all")).POST(HttpRequest.BodyPublishers.noBody()), "POST");
        assertThat(r.statusCode()).isEqualTo(HttpStatus.CONFLICT.value());
        assertThat(r.headers().firstValue(HttpHeaders.CONTENT_TYPE).orElse("")).startsWith(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
        assertThat(r.body()).contains("\"type\":\"" + TiffinBoxSessions.SESSION_STORE_NOT_INDEXED + "\"").contains("\"status\":409");
    }

    @Test
    void withoutTheCsrfTokenTheRouteIsRefusedFirst() throws Exception {
        SignedIn ravi = new SignedIn(port, "Ravi", TestUsers.RAVI);
        HttpResponse<String> r = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).build().send(
                HttpRequest.newBuilder(ravi.uri("/account/sessions/end-all")).header(HttpHeaders.AUTHORIZATION, ravi.user())
                        .POST(HttpRequest.BodyPublishers.noBody()).build(), HttpResponse.BodyHandlers.ofString());
        assertThat(r.statusCode()).isEqualTo(HttpStatus.FORBIDDEN.value());
    }
}
