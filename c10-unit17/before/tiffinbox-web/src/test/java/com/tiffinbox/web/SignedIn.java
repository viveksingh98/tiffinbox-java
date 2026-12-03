package com.tiffinbox.web;

import java.net.CookieManager;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Course 10, unit 02: a test client that says who it is. With spring-boot-starter-security on the class path every request needs a
 * principal (unit 04: Asha, the owner - her password generated per test JVM by TestUsers, never written in a test), and every
 * write needs the CSRF token of the session it is sent in (CSRF stays on, tests included). The token comes from the sign-in page's
 * hidden field, asked for once with a cookie jar; the same jar and the token go on every later request. A GET carries no token.
 */
final class SignedIn {

    private static final Pattern FIELD = Pattern.compile("name=\"_csrf\"[^>]*value=\"([A-Za-z0-9_=-]+)\"");

    private final int port;
    private final HttpClient http = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(new CookieManager()).build();
    private final String basic;
    private final String csrf;

    SignedIn(int port) throws Exception {
        this(port, "Asha", TestUsers.ASHA);
    }

    /** Course 10, unit 06: another of TestUsers' users - Ravi, for the auditor's test. */
    SignedIn(int port, String user, String password) throws Exception {
        this.port = port;
        this.basic = "Basic " + Base64.getEncoder().encodeToString((user + ":" + password).getBytes(StandardCharsets.UTF_8));
        String page = http.send(HttpRequest.newBuilder(uri("/login")).build(), HttpResponse.BodyHandlers.ofString()).body();
        Matcher m = FIELD.matcher(page);
        if (!m.find()) throw new IllegalStateException("no CSRF field on the sign-in page");
        this.csrf = m.group(1);
    }

    URI uri(String path) {
        return URI.create("http://127.0.0.1:" + port + path);
    }

    String user() {
        return basic;
    }

    /** The principal on every request; the token on every request that is not a GET, HEAD or OPTIONS. */
    HttpRequest.Builder sign(HttpRequest.Builder b, String method) {
        b.header("Authorization", basic);
        if (!method.equals("GET") && !method.equals("HEAD") && !method.equals("OPTIONS")) b.header("X-CSRF-TOKEN", csrf);
        return b;
    }

    HttpResponse<String> send(HttpRequest.Builder b, String method) throws Exception {
        return http.send(sign(b, method).build(), HttpResponse.BodyHandlers.ofString());
    }
}
