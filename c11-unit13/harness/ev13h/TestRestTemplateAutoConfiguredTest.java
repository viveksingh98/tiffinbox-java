package ev13h;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.boot.resttestclient.autoconfigure.AutoConfigureTestRestTemplate;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;

/**
 * Course 11 unit 13 harness: TestRestTemplate WITH its auto-configuration named (@AutoConfigureTestRestTemplate), on this tree's class
 * path. The context does not start; Surefire's error is the receipt (the NoClassDefFoundError line). Fails on purpose.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
@AutoConfigureTestRestTemplate
class TestRestTemplateAutoConfiguredTest {
    @Test
    void contextWithTestRestTemplateAutoConfiguration() {
        System.out.println("EV13 T1 [TestRestTemplate, set-up: @AutoConfigureTestRestTemplate] the context started");
    }
}
