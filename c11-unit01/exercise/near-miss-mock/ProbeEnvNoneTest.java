package probe01;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;

/** Course 11 unit 01 - THE EXERCISE, a NEAR MISS: MOCK instead of NONE. It loads - but MOCK is a web environment (a mock servlet
 *  context, the security chain inside): the context still needs the web, so the check refuses it by name. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.MOCK, properties = "tiffinbox.shutdown-token=not-the-real-token")
class ProbeEnvNoneTest {
    @Test void starts() { }
}
