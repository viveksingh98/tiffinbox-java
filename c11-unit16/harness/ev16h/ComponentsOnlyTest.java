package ev16h;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.SpringBootConfiguration;
import org.springframework.boot.restclient.test.autoconfigure.RestClientTest;

/**
 * Course 11 unit 16 harness (package ev16h, outside com.tiffinbox - S11.39). L2, RED ON PURPOSE: a nested @SpringBootConfiguration with NO
 * @Import - @RestClientTest(components = …) names the reader, but with no component scan nothing registers it. Its failure line is the row.
 */
@RestClientTest(components = MockServerTest.CustomerReader.class)
class ComponentsOnlyTest {

    @SpringBootConfiguration
    static class Config {
    }

    @Autowired
    MockServerTest.CustomerReader reader;

    @Test
    void componentsAlone() {
        assertThat(reader).isNotNull();
    }
}
