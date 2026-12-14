package ev17y;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;

/** EV17 harness (scratch only, outside com.tiffinbox): runs AFTER the exercise answers (class order alphabetical, ev17x < ev17y) on the same
 *  key and database; prints which answer left its customer behind, then removes them all and checks none is left (S11.5). */
@SpringBootTest(classes = com.tiffinbox.web.TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class LeftoversTest {
    @Autowired CustomerEntityRepository rows;
    @Test void whatEachAnswerLeftBehind() {
        var left = rows.findAll().stream().map(CustomerEntity::getName).filter(n -> n.startsWith("Ev17x ")).sorted().toList();
        for (String a : System.getProperty("ev17x.answers", "").split(",")) {
            if (!a.isBlank()) System.out.println("EV17Y " + a + ": its customer left in the database after the test " + left.contains("Ev17x " + a));
        }
        rows.findAll().stream().filter(c -> c.getName().startsWith("Ev17x ")).forEach(rows::delete);
        long after = rows.findAll().stream().filter(c -> c.getName().startsWith("Ev17x ")).count();
        System.out.println("EV17Y after the harness cleanup: exercise customers left " + after);
        assertThat(after).isZero();
    }
}
