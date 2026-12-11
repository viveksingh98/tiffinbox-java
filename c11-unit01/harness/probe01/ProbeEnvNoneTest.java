package probe01;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;

/** HARNESS (Course 11 unit 01): one annotation, webEnvironment = NONE; the census prints what it starts. Outside com.tiffinbox (S11.21). */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.NONE, properties = "tiffinbox.shutdown-token=not-the-real-token")
class ProbeEnvNoneTest {
    @Test void starts() { }
}
