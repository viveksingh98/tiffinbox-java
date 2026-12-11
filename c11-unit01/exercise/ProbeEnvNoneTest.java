package probe01;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;

/** Course 11 unit 01 - THE EXERCISE, shipped BROKEN: make ProbeEnvNoneTest load: give it a context that needs no web server.
 *  As shipped it asks for NONE on TiffinBoxApp, whose security chain needs HttpSecurity - a web bean NONE never makes. */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.NONE, properties = "tiffinbox.shutdown-token=not-the-real-token")
class ProbeEnvNoneTest {
    @Test void starts() { }
}
