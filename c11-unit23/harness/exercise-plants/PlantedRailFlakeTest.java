package harness23;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.OrderQueue;
import com.tiffinbox.TiffinBoxProperties;
import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/**
 * PLANTED FLAKE — Course 11, unit 23 (2026-12-15). Not a TiffinBox test: a harness of its own, package harness23, outside the
 * com.tiffinbox scan. A rail of the test's own (the kitchen OrderQueue, built from the context's TiffinBoxProperties: the cooks),
 * K orders placed, then a sleep standing in for a barrier, then the cooked count asserted. Whether the cooks finish inside the
 * sleep is a bet. K = system property plant.k (printed).
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class PlantedRailFlakeTest {

    static final int K = Integer.getInteger("plant.k", 30000);

    @Autowired TiffinBoxProperties settings;
    OrderQueue rail;

    @Test
    void theRailIsEmptyAfterTheBet() throws Exception {
        rail = new OrderQueue(settings);
        for (int i = 0; i < K; i++) {
            rail.place(new OrderQueue.Order("Ravi", 240));
        }
        java.util.concurrent.TimeUnit.MILLISECONDS.sleep(1500);   // NEAR MISS: a longer bet, spelled another way (RED-C11-U23 #286)
        int cooked = rail.cooked();
        System.out.println("PLANT23 K=" + K + " cooks=" + settings.cooks() + " cooked after the bet: " + (cooked == K ? "all" : "not all"));
        assertThat(cooked).isEqualTo(K);
    }

    @AfterEach
    void closeTheRail() throws Exception {
        if (rail != null) rail.close();
    }
}
