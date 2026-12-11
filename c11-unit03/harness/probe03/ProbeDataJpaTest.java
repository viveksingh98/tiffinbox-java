package probe03;

import org.junit.jupiter.api.Test;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.test.context.ContextConfiguration;
import slice.DataSlice;

/** HARNESS (Course 11 unit 03; the S1 probe's class, its package moved): @DataJpaTest from DataSlice, on the replaced embedded database. */
@DataJpaTest(properties = "tiffinbox.shutdown-token=not-the-real-token")
@ContextConfiguration(classes = DataSlice.class)
class ProbeDataJpaTest {
    @Test void starts() { }
}
