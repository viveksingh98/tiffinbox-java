package probe03;

import org.junit.jupiter.api.Test;
import org.springframework.boot.data.mongodb.test.autoconfigure.DataMongoTest;
import org.springframework.test.context.ContextConfiguration;
import slice.MongoSlice;

/** HARNESS (Course 11 unit 03): @DataMongoTest BARE from MongoSlice - no container, no property, no profile. Whatever happens is the row. */
@DataMongoTest
@ContextConfiguration(classes = MongoSlice.class)
class ProbeDataMongoTest {
    @Test void starts() { }
}
