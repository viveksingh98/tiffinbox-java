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
    static final String REMEMBER_ME_KEY = generated();

    private static String generated() {
        byte[] b = new byte[16];
        RANDOM.nextBytes(b);
        return HexFormat.of().formatHex(b);
    }

    @Override
    public void postProcessEnvironment(ConfigurableEnvironment environment, SpringApplication application) {
        environment.getPropertySources().addLast(new MapPropertySource("tiffinbox-test-users",
                Map.of("tiffinbox.users.asha", ASHA, "tiffinbox.users.ravi", RAVI, "tiffinbox.remember-me-key", REMEMBER_ME_KEY)));
    }
}
