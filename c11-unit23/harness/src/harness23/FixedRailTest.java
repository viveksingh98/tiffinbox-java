package harness23;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.OrderQueue;
import com.tiffinbox.TiffinBoxProperties;
import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/**
 * The planted flake's FIXED TWIN — Course 11, unit 23 (2026-12-15), package harness23. The same rail and K orders; the test closes
 * the rail (the barrier: close() returns only when every cook has finished), then asserts the count. No sleep, no limit.
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class FixedRailTest {

    static final int K = Integer.getInteger("plant.k", 30000);

    @Autowired TiffinBoxProperties settings;

    @Test
    void theRailIsEmptyOnceItIsClosed() throws Exception {
        OrderQueue rail = new OrderQueue(settings);
        for (int i = 0; i < K; i++) {
            rail.place(new OrderQueue.Order("Ravi", 240));
        }
        rail.close();                                      // the barrier
        System.out.println("FIXED23 K=" + K + " cooks=" + settings.cooks() + " cooked after close: " + (rail.cooked() == K ? "all" : "not all"));
        assertThat(rail.cooked()).isEqualTo(K);
    }
}
