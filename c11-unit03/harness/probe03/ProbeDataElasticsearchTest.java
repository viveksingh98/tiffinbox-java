package probe03;

import org.junit.jupiter.api.Test;
import org.springframework.boot.data.elasticsearch.test.autoconfigure.DataElasticsearchTest;
import org.springframework.test.context.ContextConfiguration;
import slice.ElasticsearchSlice;

/** HARNESS (Course 11 unit 03): @DataElasticsearchTest BARE from ElasticsearchSlice - no container, no property, no profile. Whatever happens is the row. */
@DataElasticsearchTest
@ContextConfiguration(classes = ElasticsearchSlice.class)
class ProbeDataElasticsearchTest {
    @Test void starts() { }
}
