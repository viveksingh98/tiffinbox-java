package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.CookieManager;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;

/** Course 10, unit 12: the owner's Actuator wants the password AND TiffinBox's TOTP; the password alone is sent to the code page. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
class MfaTest {

    private static final Pattern CSRF = Pattern.compile("name=\"_csrf\"[^>]*value=\"([A-Za-z0-9_=-]+)\"");
    private static final String SCOPE = "/actuator/prometheus";

    @LocalServerPort int port;

    @Test
    void thePasswordAloneIsSentToTheCodePage() throws Exception {
        HttpClient asha = browser();
        assertThat(signIn(asha, "Asha", TestUsers.ASHA).statusCode()).isEqualTo(302);
        HttpResponse<String> scope = get(asha, SCOPE);
        assertThat(scope.statusCode()).isEqualTo(302);
        assertThat(scope.headers().firstValue("Location").orElse("")).endsWith("/login/totp?factor.type=totp&factor.reason=missing");
        assertThat(get(asha, "/revenue").statusCode()).isEqualTo(200);
        // the owner's one destructive act wants the second factor too: the password alone never reaches the shutdown token's check
        HttpResponse<String> stop = post(asha, "/shutdown", "_csrf=" + csrf(asha, "/login/totp"));
        assertThat(stop.statusCode()).isEqualTo(302);
        assertThat(stop.headers().firstValue("Location").orElse("")).endsWith("/login/totp?factor.type=totp&factor.reason=missing");
    }

    @Test
    void theCodeFinishesTheSignInOnce() throws Exception {
        CookieManager jar = new CookieManager();
        HttpClient asha = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(jar).build();
        signIn(asha, "Asha", TestUsers.ASHA);
        get(asha, SCOPE);
        String before = session(jar);
        String issuedBefore = csrf(asha, "/login/totp");   // a CSRF token issued before the second factor
        String code = codeNow(0);
        HttpResponse<String> sent = postCode(asha, code);
        assertThat(sent.statusCode()).isEqualTo(302);
        assertThat(session(jar)).isNotEqualTo(before);   // a new session id at the second factor
        assertThat(sent.headers().firstValue("Location").orElse("")).doesNotContain("error");
        assertThat(get(asha, SCOPE).statusCode()).isEqualTo(200);
        assertThat(post(asha, "/logout", "_csrf=" + issuedBefore).statusCode()).isEqualTo(403);   // the elevation rotated the CSRF token
        HttpClient again = browser();
        signIn(again, "Asha", TestUsers.ASHA);
        assertThat(postCode(again, code).headers().firstValue("Location").orElse("")).endsWith("/login/totp?error");
        assertThat(get(again, SCOPE).statusCode()).isEqualTo(302);
    }

    @Test
    void aWrongCodeIsRefused() throws Exception {
        HttpClient asha = browser();
        signIn(asha, "Asha", TestUsers.ASHA);
        String wrong = wrongCode(TestUsers.ASHA_TOTP);
        assertThat(postCode(asha, wrong).headers().firstValue("Location").orElse("")).endsWith("/login/totp?error");
        assertThat(get(asha, SCOPE).statusCode()).isEqualTo(302);
        assertThat(post(asha, "/login/totp", "code=" + wrong).statusCode()).isEqualTo(403);   // no CSRF token, no code check (S10.22)
    }

    /** RFC 4226 section 7.3: a limit on wrong codes, per user - it outlives the session and refuses even the right code. Ravi's lock. */
    @Test
    void fiveWrongCodesLockTheCodeStepForThatUser() throws Exception {
        HttpClient ravi = browser();
        signIn(ravi, "Ravi", TestUsers.RAVI);
        String wrong = wrongCode(TestUsers.RAVI_TOTP);
        for (int i = 1; i < 5; i++) {   // the limit as the lesson says it: five (a literal here, so a changed constant turns this red)
            assertThat(postCode(ravi, wrong).headers().firstValue("Location").orElse("")).as("wrong code %d", i).endsWith("/login/totp?error");
        }
        assertThat(postCode(ravi, wrong).headers().firstValue("Location").orElse("")).endsWith("/login?locked");
        assertThat(get(ravi, "/login/totp").statusCode()).isEqualTo(401);   // the password session ended: a program now gets Basic's 401
        HttpClient again = browser();
        signIn(again, "Ravi", TestUsers.RAVI);
        assertThat(postCode(again, codeNow(TestUsers.RAVI_TOTP, 0)).headers().firstValue("Location").orElse("")).endsWith("/login?locked");
    }

    /** The window as configured: one step back is accepted, two steps back is not (provider alone, a fixed clock). */
    @Test
    void aCodeTwoStepsOldIsRefused() {
        long step = 60_000_000L;
        var clock = java.time.Clock.fixed(java.time.Instant.ofEpochSecond(step * TiffinBoxTotp.STEP_SECONDS), java.time.ZoneOffset.UTC);
        var provider = new TiffinBoxTotp.TotpProvider(new org.springframework.mock.env.MockEnvironment().withProperty("tiffinbox.totp.asha", TestUsers.ASHA_TOTP), clock);
        byte[] key = TiffinBoxTotp.base32(TestUsers.ASHA_TOTP);
        org.assertj.core.api.Assertions.assertThatThrownBy(() -> provider.authenticate(token(String.format("%06d", TiffinBoxTotp.code(key, step - 2)))))
                .isInstanceOf(org.springframework.security.authentication.BadCredentialsException.class);
        assertThat(provider.authenticate(token(String.format("%06d", TiffinBoxTotp.code(key, step - 1)))).getAuthorities())
                .anyMatch(a -> TiffinBoxTotp.FACTOR_TOTP.equals(a.getAuthority()));
    }

    /** RFC 6238 section 5.2 under load: eight requests carrying one code at the same moment - exactly one passes, 200 rounds. */
    @Test
    void oneCodeIsAcceptedOnceEvenWhenSentTwiceAtOnce() throws Exception {
        var millis = new java.util.concurrent.atomic.AtomicLong();
        var clock = new java.time.Clock() {
            public java.time.ZoneId getZone() { return java.time.ZoneOffset.UTC; }
            public java.time.Clock withZone(java.time.ZoneId zone) { return this; }
            public java.time.Instant instant() { return java.time.Instant.ofEpochMilli(millis.get()); }
        };
        var provider = new TiffinBoxTotp.TotpProvider(new org.springframework.mock.env.MockEnvironment().withProperty("tiffinbox.totp.asha", TestUsers.ASHA_TOTP), clock);
        byte[] key = TiffinBoxTotp.base32(TestUsers.ASHA_TOTP);
        try (var pool = java.util.concurrent.Executors.newFixedThreadPool(8)) {
            for (int round = 0; round < 200; round++) {
                long step = 60_000_000L + round;
                millis.set(step * TiffinBoxTotp.STEP_SECONDS * 1000);
                String code = String.format("%06d", TiffinBoxTotp.code(key, step));
                var gate = new java.util.concurrent.CyclicBarrier(8);
                var passed = new java.util.concurrent.atomic.AtomicInteger();
                var all = new java.util.ArrayList<java.util.concurrent.Future<?>>();
                for (int i = 0; i < 8; i++) all.add(pool.submit(() -> {
                    gate.await();
                    try { provider.authenticate(token(code)); passed.incrementAndGet(); } catch (org.springframework.security.core.AuthenticationException refused) { }
                    return null;
                }));
                for (var f : all) f.get();
                assertThat(passed.get()).as("round %d", round).isEqualTo(1);
            }
        }
    }

    private static TiffinBoxTotp.TotpCodeToken token(String code) {
        var signedIn = org.springframework.security.authentication.UsernamePasswordAuthenticationToken.authenticated("Asha", null,
                java.util.List.of(org.springframework.security.core.authority.FactorGrantedAuthority.fromAuthority("FACTOR_PASSWORD")));
        return new TiffinBoxTotp.TotpCodeToken(signedIn, code);
    }

    @Test
    void basicAndRaviStayOutOfTheActuator() throws Exception {
        HttpClient plain = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).build();
        String basic = "Basic " + Base64.getEncoder().encodeToString(("Asha:" + TestUsers.ASHA).getBytes(StandardCharsets.UTF_8));
        HttpResponse<String> b = plain.send(HttpRequest.newBuilder(uri(SCOPE)).header("Authorization", basic).build(), HttpResponse.BodyHandlers.ofString());
        assertThat(b.statusCode()).isEqualTo(302);
        assertThat(b.headers().firstValue("Location").orElse("")).endsWith("/login/totp?factor.type=totp&factor.reason=missing");
        HttpClient ravi = browser();
        signIn(ravi, "Ravi", TestUsers.RAVI);
        assertThat(get(ravi, SCOPE).statusCode()).isEqualTo(403);
    }

    @org.springframework.beans.factory.annotation.Autowired TiffinBoxCodes.TiffinBoxOutbox outbox;

    /** The scope is the Actuator only: unit 11's code and unit 09's cookie still open Asha's pages; neither opens the Actuator. */
    @Test
    void theCodeAndTheCookieKeepTheirPagesButNotTheActuator() throws Exception {
        HttpClient first = browser();
        post(first, "/ott/generate", "username=Asha&_csrf=" + csrf(first, "/login"));
        String token = outbox.take("Asha").orElseThrow();
        HttpClient byCode = browser();
        HttpResponse<String> in = post(byCode, "/login/ott", "token=" + URLEncoder.encode(token, StandardCharsets.UTF_8) + "&_csrf=" + csrf(byCode, "/login/ott"));
        assertThat(in.headers().firstValue("Location").orElse("")).endsWith("/");
        assertThat(get(byCode, "/revenue").statusCode()).isEqualTo(200);
        HttpResponse<String> codeScope = get(byCode, SCOPE);
        System.out.println("MFA-PROBE one-time code -> " + SCOPE + " " + codeScope.statusCode() + " " + codeScope.headers().firstValue("Location").orElse("-").replaceAll(":[0-9]+/", ":<port>/"));
        assertThat(codeScope.statusCode()).isEqualTo(401);

        HttpClient form = browser();
        HttpResponse<String> login = post(form, "/login", "username=Asha&password=" + URLEncoder.encode(TestUsers.ASHA, StandardCharsets.UTF_8) + "&remember-me=on&_csrf=" + csrf(form, "/login"));
        String cookie = login.headers().allValues("Set-Cookie").stream().filter(c -> c.startsWith("remember-me=")).findFirst().orElseThrow();
        String value = cookie.substring("remember-me=".length(), cookie.indexOf(';'));
        HttpClient plain = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).build();
        assertThat(plain.send(HttpRequest.newBuilder(uri("/revenue")).header("Cookie", "remember-me=" + value).build(), HttpResponse.BodyHandlers.ofString()).statusCode()).isEqualTo(200);
        HttpResponse<String> cookieScope = plain.send(HttpRequest.newBuilder(uri(SCOPE)).header("Cookie", "remember-me=" + value).build(), HttpResponse.BodyHandlers.ofString());
        System.out.println("MFA-PROBE remember-me cookie alone -> " + SCOPE + " " + cookieScope.statusCode() + " " + cookieScope.headers().firstValue("Location").orElse("-").replaceAll(":[0-9]+/", ":<port>/"));
        assertThat(cookieScope.statusCode()).isEqualTo(401);
    }

    /** The code check is the RFCs': RFC 4226 Appendix D's ten HOTP values, RFC 6238 Appendix B's SHA1 times (last six digits), RFC 4648's base32. */
    @Test
    void theCodeCheckIsTheRfcs() {
        byte[] key = "12345678901234567890".getBytes(StandardCharsets.US_ASCII);
        int[] hotp = {755224, 287082, 359152, 969429, 338314, 254676, 287922, 162583, 399871, 520489};
        for (int c = 0; c < hotp.length; c++) assertThat(TiffinBoxTotp.code(key, c)).as("RFC 4226 counter %d", c).isEqualTo(hotp[c]);
        long[][] totp = {{59L, 287082}, {1111111109L, 81804}, {1111111111L, 50471}, {1234567890L, 5924}, {2000000000L, 279037}, {20000000000L, 353130}};
        for (long[] v : totp) assertThat(TiffinBoxTotp.code(key, v[0] / 30)).as("RFC 6238 T=%d", v[0]).isEqualTo((int) v[1]);
        assertThat(new String(TiffinBoxTotp.base32("MZXW6YTBOI======"), StandardCharsets.US_ASCII)).isEqualTo("foobar");
    }

    private String codeNow(int offset) { return codeNow(TestUsers.ASHA_TOTP, offset); }

    private static String codeNow(String secret, int offset) {
        long step = System.currentTimeMillis() / 1000 / TiffinBoxTotp.STEP_SECONDS + offset;
        return String.format("%06d", TiffinBoxTotp.code(TiffinBoxTotp.base32(secret), step));
    }

    private static String wrongCode(String secret) {
        String wrong = codeNow(secret, 0);
        while (wrong.equals(codeNow(secret, 0)) || wrong.equals(codeNow(secret, -1))) wrong = String.format("%06d", (Integer.parseInt(wrong) + 1) % 1_000_000);
        return wrong;
    }

    private static String session(CookieManager jar) {
        return jar.getCookieStore().getCookies().stream().filter(c -> c.getName().equals("JSESSIONID")).map(java.net.HttpCookie::getValue).findFirst().orElse("");
    }

    private HttpClient browser() {
        return HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).cookieHandler(new CookieManager()).build();
    }

    private String csrf(HttpClient h, String path) throws Exception {
        Matcher m = CSRF.matcher(get(h, path).body());
        assertThat(m.find()).isTrue();
        return m.group(1);
    }

    private HttpResponse<String> signIn(HttpClient h, String user, String password) throws Exception {
        String form = "username=" + user + "&password=" + URLEncoder.encode(password, StandardCharsets.UTF_8) + "&_csrf=" + csrf(h, "/login");
        return post(h, "/login", form);
    }

    private HttpResponse<String> postCode(HttpClient h, String code) throws Exception {
        return post(h, "/login/totp", "code=" + code + "&_csrf=" + csrf(h, "/login/totp"));
    }

    private HttpResponse<String> post(HttpClient h, String path, String form) throws Exception {
        return h.send(HttpRequest.newBuilder(uri(path)).header("Content-Type", "application/x-www-form-urlencoded")
                .POST(HttpRequest.BodyPublishers.ofString(form)).build(), HttpResponse.BodyHandlers.ofString());
    }

    private HttpResponse<String> get(HttpClient h, String path) throws Exception {
        return h.send(HttpRequest.newBuilder(uri(path)).build(), HttpResponse.BodyHandlers.ofString());
    }

    private URI uri(String path) { return URI.create("http://127.0.0.1:" + port + path); }
}
