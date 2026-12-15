package harness23;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.OrderQueue;
import com.tiffinbox.TiffinBoxProperties;
import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.RepeatedTest;
import org.junit.jupiter.api.RepetitionInfo;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/** NEAR MISS (unit 23 exercise): the planted bet under @RepeatedTest(5) — five repetitions inside ONE test JVM. Package harness23. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class RepeatedRailTest {

    static final int K = Integer.getInteger("plant.k", 30000);

    @Autowired TiffinBoxProperties settings;
    OrderQueue rail;

    @RepeatedTest(5)
    void theRailIsEmptyAfterTheBetAgain(RepetitionInfo info) throws Exception {
        rail = new OrderQueue(settings);
        for (int i = 0; i < K; i++) {
            rail.place(new OrderQueue.Order("Ravi", 240));
        }
        Thread.sleep(1);                                   // the planted bet, repeated
        int cooked = rail.cooked();
        System.out.println("REPEAT23 K=" + K + " repetition " + info.getCurrentRepetition() + " cooked after the bet: " + (cooked == K ? "all" : "not all"));
        assertThat(cooked).isEqualTo(K);
    }

    @AfterEach
    void closeTheRail() throws Exception {
        if (rail != null) rail.close();
    }
}
