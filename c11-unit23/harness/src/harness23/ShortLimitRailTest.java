package harness23;

import static org.awaitility.Awaitility.await;
import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.OrderQueue;
import com.tiffinbox.TiffinBoxProperties;
import com.tiffinbox.web.TiffinBoxApp;
import java.time.Duration;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/** NEAR MISS (unit 23 exercise): Awaitility with a short limit (the same limit as the longer sleep), polled. Still a bet on the limit. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class ShortLimitRailTest {

    static final int K = Integer.getInteger("plant.k", 30000);

    @Autowired TiffinBoxProperties settings;
    OrderQueue rail;

    @Test
    void theRailIsEmptyWithinTheLimit() throws Exception {
        rail = new OrderQueue(settings);
        for (int i = 0; i < K; i++) {
            rail.place(new OrderQueue.Order("Ravi", 240));
        }
        try {
            await().pollDelay(Duration.ZERO).pollInterval(Duration.ofMillis(1)).atMost(Duration.ofMillis(100))
                   .until(() -> rail.cooked() == K);
        } finally {
            System.out.println("LIMIT23 K=" + K + " cooked at the limit: " + (rail.cooked() == K ? "all" : "not all"));
        }
        assertThat(rail.cooked()).isEqualTo(K);
    }

    @AfterEach
    void closeTheRail() throws Exception {
        if (rail != null) rail.close();
    }
}
