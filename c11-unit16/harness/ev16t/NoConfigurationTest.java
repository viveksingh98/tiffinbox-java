package ev16t;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.boot.restclient.test.autoconfigure.RestClientTest;

/**
 * Course 11 unit 16 harness (package ev16t, outside com.tiffinbox - S11.39). L1, RED ON PURPOSE: @RestClientTest as Course 9 would first
 * write it in tiffinbox-client, with no configuration of its own. The module has no @SpringBootConfiguration to find. Its failure line is the row.
 */
@RestClientTest
class NoConfigurationTest {

    @Test
    void theSliceStarts() {
        assertThat(true).isTrue();
    }
}
