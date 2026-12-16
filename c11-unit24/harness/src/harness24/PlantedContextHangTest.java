package harness24;

import java.util.concurrent.CountDownLatch;
import org.junit.jupiter.api.Test;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.test.context.junit.jupiter.SpringJUnitConfig;

/**
 * PLANTED (Course 11 S5 probe, 2026-12-15) - scratch copy only, never shipped. A hang by construction in a different place: the test
 * method is empty; the CONTEXT never finishes loading, because one bean's factory method waits on a latch nothing ever opens. Run only
 * by -Dtest.
 */
@SpringJUnitConfig(PlantedContextHangTest.Config.class)
class PlantedContextHangTest {

    @Test
    void neverReachedBecauseTheContextNeverLoads() {
    }

    @Configuration(proxyBeanMethods = false)
    static class Config {
        @Bean
        Object aBeanThatNeverFinishes() throws InterruptedException {
            new CountDownLatch(1).await();
            return new Object();
        }
    }
}
