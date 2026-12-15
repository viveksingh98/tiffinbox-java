package harness23;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.OrderQueue;
import com.tiffinbox.TiffinBoxProperties;
import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/** NEAR MISS (unit 23 exercise): the planted bet with a longer sleep. Still a bet. Package harness23. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class LongerSleepRailTest {

    static final int K = Integer.getInteger("plant.k", 30000);

    @Autowired TiffinBoxProperties settings;
    OrderQueue rail;

    @Test
    void theRailIsEmptyAfterALongerBet() throws Exception {
        rail = new OrderQueue(settings);
        for (int i = 0; i < K; i++) {
            rail.place(new OrderQueue.Order("Ravi", 240));
        }
        Thread.sleep(100);                                 // NEAR MISS: a longer bet
        int cooked = rail.cooked();
        System.out.println("LONGER23 K=" + K + " cooked after the longer bet: " + (cooked == K ? "all" : "not all"));
        assertThat(cooked).isEqualTo(K);
    }

    @AfterEach
    void closeTheRail() throws Exception {
        if (rail != null) rail.close();
    }
}
