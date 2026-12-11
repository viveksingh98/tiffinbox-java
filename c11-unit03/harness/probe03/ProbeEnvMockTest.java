package probe03;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;

/** HARNESS (Course 11 unit 03): the reference row - unit 01's one-annotation MOCK probe, unchanged but its package. Outside com.tiffinbox (S11.21). */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.MOCK, properties = "tiffinbox.shutdown-token=not-the-real-token")
class ProbeEnvMockTest {
    @Test void starts() { }
}
