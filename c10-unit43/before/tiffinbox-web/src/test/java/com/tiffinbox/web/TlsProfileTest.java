package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.InputStream;
import java.net.CookieManager;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.attribute.PosixFilePermissions;
import java.security.KeyStore;
import java.security.SecureRandom;
import java.security.cert.Certificate;
import java.util.HexFormat;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import javax.net.ssl.SSLContext;
import javax.net.ssl.TrustManagerFactory;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.test.context.ActiveProfiles;

/**
 * Course 10, unit 40: the profile "tls" - the whole application over https on H2 in memory. Before the context starts, this test makes
 * its own PKCS12 keystore with the JDK's keytool (a password generated per test JVM, in a file only its owner reads) under
 * target/tls-test/ - never in a source folder, never committed - and gives Boot the profile's two inputs the way a real start gets
 * them: the keystore file, and the password as the config tree's file secrets/spring/ssl/bundle/jks/tiffinbox/keystore/password
 * (spring.config.import of that test folder). The client trusts that one certificate and nothing else. One assertion per line.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = {"tiffinbox.shutdown-token=not-the-real-token",
                "spring.ssl.bundle.jks.tiffinbox.keystore.location=file:target/tls-test/tls/tiffinbox.p12",
                "spring.config.import=optional:configtree:target/tls-test/secrets/"})
@ActiveProfiles("tls")
class TlsProfileTest {

    static final Path DIR = Path.of("target/tls-test");
    static final String STORE_PASSWORD = generated();
    static final SSLContext TRUST_THIS_KEY = makeKeystore();
    private static final Pattern FIELD = Pattern.compile("name=\"_csrf\"[^>]*value=\"([A-Za-z0-9_=-]+)\"");

    private static String generated() {
        byte[] b = new byte[16];
        new SecureRandom().nextBytes(b);
        return HexFormat.of().formatHex(b);
    }

    /** keytool -genkeypair (CN=localhost, SAN localhost and 127.0.0.1) into target/tls-test/tls/tiffinbox.p12; the password file. */
    static SSLContext makeKeystore() {
        try {
            Path tls = DIR.resolve("tls"), pw = DIR.resolve("keytool-password"), p12 = tls.resolve("tiffinbox.p12");
            Path secret = DIR.resolve("secrets/spring/ssl/bundle/jks/tiffinbox/keystore/password");
            Files.createDirectories(tls);
            Files.createDirectories(secret.getParent());
            Files.deleteIfExists(p12);
            for (Path f : new Path[] {pw, secret}) {
                Files.deleteIfExists(f);
                Files.createFile(f, PosixFilePermissions.asFileAttribute(PosixFilePermissions.fromString("rw-------")));
            }
            Files.writeString(pw, STORE_PASSWORD);
            Process k = new ProcessBuilder(Path.of(System.getProperty("java.home"), "bin", "keytool").toString(), "-genkeypair", "-alias", "tiffinbox",
                    "-keyalg", "RSA", "-keysize", "2048", "-storetype", "PKCS12", "-keystore", p12.toString(), "-storepass:file", pw.toString(),
                    "-dname", "CN=localhost", "-ext", "SAN=dns:localhost,ip:127.0.0.1", "-validity", "2").redirectErrorStream(true).start();
            k.getInputStream().transferTo(java.io.OutputStream.nullOutputStream());
            if (k.waitFor() != 0) throw new IllegalStateException("keytool exit " + k.exitValue());
            Files.delete(pw);
            Files.writeString(secret, STORE_PASSWORD);
            KeyStore ks = KeyStore.getInstance("PKCS12");
            try (InputStream in = Files.newInputStream(p12)) { ks.load(in, STORE_PASSWORD.toCharArray()); }
            Certificate cert = ks.getCertificate("tiffinbox");
            KeyStore trust = KeyStore.getInstance("PKCS12");
            trust.load(null, null);
            trust.setCertificateEntry("run", cert);
            TrustManagerFactory tmf = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm());
            tmf.init(trust);
            SSLContext ctx = SSLContext.getInstance("TLS");
            ctx.init(null, tmf.getTrustManagers(), null);
            return ctx;
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    @LocalServerPort int port;

    final HttpClient http = HttpClient.newBuilder().sslContext(TRUST_THIS_KEY).cookieHandler(new CookieManager()).build();

    URI uri(String path) {
        return URI.create("https://localhost:" + port + path);
    }

    /** The profile starts on the keystore, answers https, and a client that offers h2 gets HTTP/2. */
    @Test
    void answersHttpsOverHttp2() throws Exception {
        HttpResponse<String> r = http.send(HttpRequest.newBuilder(uri("/login")).header("Accept", "text/html").build(), HttpResponse.BodyHandlers.ofString());
        assertThat(r.statusCode()).as("GET https://localhost:<port>/login").isEqualTo(200);
        assertThat(r.version()).as("its HTTP version").isEqualTo(HttpClient.Version.HTTP_2);
    }

    /** Over https the sign-in's session cookie carries Secure - with no server.servlet.session.cookie.secure key anywhere. */
    @Test
    void sessionCookieIsSecureOverHttps() throws Exception {
        String page = http.send(HttpRequest.newBuilder(uri("/login")).header("Accept", "text/html").build(), HttpResponse.BodyHandlers.ofString()).body();
        Matcher m = FIELD.matcher(page);
        String form = "username=Asha&password=" + URLEncoder.encode(TestUsers.ASHA, StandardCharsets.UTF_8) + "&_csrf=" + (m.find() ? m.group(1) : "");
        HttpResponse<String> in = http.send(HttpRequest.newBuilder(uri("/login")).POST(HttpRequest.BodyPublishers.ofString(form))
                .header("Content-Type", "application/x-www-form-urlencoded").header("Accept", "text/html").build(), HttpResponse.BodyHandlers.ofString());
        assertThat(in.statusCode()).as("POST /login as Asha over https").isEqualTo(302);
        String cookie = in.headers().allValues("set-cookie").stream().filter(c -> c.startsWith("JSESSIONID=")).findFirst().orElse("");
        assertThat(cookie).as("the sign-in's JSESSIONID Set-Cookie over https").contains("; Secure");
    }
}
