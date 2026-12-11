package probe01;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;

/** HARNESS (Course 11 unit 01): one annotation, webEnvironment = RANDOM_PORT; the census prints what it starts. Outside com.tiffinbox (S11.21). */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
class ProbeEnvRandomportTest {
    @Test void starts() { }
}
