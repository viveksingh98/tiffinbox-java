package com.tiffinbox.web;

import java.security.SecureRandom;
import java.util.HexFormat;
import java.util.Map;
import org.springframework.boot.EnvironmentPostProcessor;
import org.springframework.boot.SpringApplication;
import org.springframework.core.env.ConfigurableEnvironment;
import org.springframework.core.env.MapPropertySource;

/**
 * Course 10, unit 04: the two users' passwords for the tests - generated once per test JVM, never written in a source or a file.
 * TiffinBoxSecurity reads tiffinbox.users.asha and tiffinbox.users.ravi (the config tree in a real start); in a test this processor,
 * named in the test sources' META-INF/spring.factories, puts both into every test context's environment. SignedIn reads them back.
 */
public final class TestUsers implements EnvironmentPostProcessor {

    private static final SecureRandom RANDOM = new SecureRandom();
    static final String ASHA = generated();
    static final String RAVI = generated();
    /** Course 10, unit 34: the kitchen user Kiran (V9). */
    static final String KIRAN = generated();
    static final String REMEMBER_ME_KEY = generated();
    /** Course 10, unit 12: Asha's TOTP secret - 20 random bytes as base32 (the authenticator's alphabet), generated per test JVM. */
    static final String ASHA_TOTP = base32Secret();
    /** Ravi's, so the wrong-code limit is measured on a user whose lock no other test needs. */
    static final String RAVI_TOTP = base32Secret();

    private static String generated() {
        byte[] b = new byte[16];
        RANDOM.nextBytes(b);
        return HexFormat.of().formatHex(b);
    }

    private static String base32Secret() {
        byte[] b = new byte[20];
        RANDOM.nextBytes(b);
        String a = "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567";
        StringBuilder s = new StringBuilder();
        int buffer = 0, bits = 0;
        for (byte x : b) {
            buffer = (buffer << 8) | (x & 0xff);
            bits += 8;
            while (bits >= 5) { s.append(a.charAt((buffer >> (bits - 5)) & 31)); bits -= 5; }
        }
        return s.toString();
    }

    @Override
    public void postProcessEnvironment(ConfigurableEnvironment environment, SpringApplication application) {
        environment.getPropertySources().addLast(new MapPropertySource("tiffinbox-test-users",
                Map.of("tiffinbox.users.asha", ASHA, "tiffinbox.users.ravi", RAVI, "tiffinbox.users.kiran", KIRAN, "tiffinbox.remember-me-key", REMEMBER_ME_KEY,
                        "tiffinbox.totp.asha", ASHA_TOTP, "tiffinbox.totp.ravi", RAVI_TOTP)));
    }
}
