package probe03;

import org.junit.jupiter.api.Test;
import org.springframework.boot.data.jdbc.test.autoconfigure.DataJdbcTest;
import org.springframework.test.context.ContextConfiguration;
import slice.JdbcSlice;

/** HARNESS (Course 11 unit 03; the S1 probe's class, its package moved): @DataJdbcTest from JdbcSlice, on the replaced embedded database. */
@DataJdbcTest(properties = "tiffinbox.shutdown-token=not-the-real-token")
@ContextConfiguration(classes = JdbcSlice.class)
class ProbeDataJdbcTest {
    @Test void starts() { }
}
