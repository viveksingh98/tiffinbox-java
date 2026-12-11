package probe03;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.redis.test.autoconfigure.DataRedisTest;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.test.context.ContextConfiguration;
import slice.RedisSlice;

/** HARNESS (Course 11 unit 03): @DataRedisTest with NO Redis running - the stand-in address 127.0.0.1:22129 (unit 03's band, never bound). */
@DataRedisTest(properties = {"spring.data.redis.host=127.0.0.1", "spring.data.redis.port=22129", "spring.data.redis.timeout=2s", "spring.data.redis.connect-timeout=2s"})
@ContextConfiguration(classes = RedisSlice.class)
class ProbeDataRedisTest {
    @Autowired StringRedisTemplate redis;

    @Test
    void firstCall() throws Exception {
        Process p = new ProcessBuilder("lsof", "-nP", "-iTCP:22129", "-sTCP:LISTEN").redirectErrorStream(true).start();
        long l = new String(p.getInputStream().readAllBytes()).lines().filter(s -> s.contains("LISTEN")).count();
        p.waitFor();
        System.out.println("U03 REDIS context started · template " + redis.getClass().getSimpleName() + " · listeners on 22129 before the call (lsof): " + l);
        try {
            redis.opsForValue().get("probe");
            System.out.println("U03 REDIS first call returned");
        } catch (RuntimeException e) {
            System.out.println("U03 REDIS first call threw " + e.getClass().getName() + ": " + String.valueOf(e.getMessage()).replaceAll("\\s+", " "));
        }
    }
}
