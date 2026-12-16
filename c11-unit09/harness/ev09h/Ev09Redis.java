package ev09h;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Properties;
import java.util.TreeMap;

import org.springframework.boot.autoconfigure.service.connection.ConnectionDetails;
import org.springframework.context.ApplicationContext;
import org.springframework.data.redis.connection.RedisConnection;
import org.springframework.data.redis.core.RedisCallback;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.testcontainers.containers.GenericContainer;

/**
 * Course 11, unit 09 (LABELLED harness, package ev09h): the one test body every Redis variant runs. It prints the service that answered
 * (Redis's own INFO server: redis_version, read through the slice's StringRedisTemplate) beside the image name the container was given and
 * the context's ConnectionDetails beans, and ASSERTS that Redis answered (the value written is read back; a version was printed) - S11.31.
 */
public final class Ev09Redis {
    private Ev09Redis() {}

    public static final String DIGEST = "redis@sha256:7958cfbb9d152f87dadfbc89f1b0b15938f0b81ff8982feb327476f4911935c3";
    /** A local tag of the same image, made by receipts.sh with docker tag (no pull) and removed by it: a name that does not say redis. */
    public static final String TAG = "c11u09-cache:ev09";

    public static void answer(String variant, ApplicationContext ctx, StringRedisTemplate strings, GenericContainer<?> c) {
        strings.opsForValue().set("ev09:" + variant, "Ravi");
        String back = strings.opsForValue().get("ev09:" + variant);
        Properties info = strings.execute((RedisCallback<Properties>) (RedisConnection rc) -> rc.serverCommands().info("server"));
        String version = info == null ? null : info.getProperty("redis_version");
        TreeMap<String, String> cd = new TreeMap<>();
        ctx.getBeansOfType(ConnectionDetails.class, false, false).forEach((n, b) -> cd.put(n, b.getClass().getSimpleName()));
        System.out.println("EV09N [" + variant + "] image " + c.getDockerImageName() + " · connectionDetails " + cd
                + " · the service that answered: Redis " + version + " · value read back " + back);
        assertThat(version).matches("[0-9]+\\.[0-9]+\\.[0-9]+");
        assertThat(back).isEqualTo("Ravi");
        strings.delete("ev09:" + variant);
    }
}
