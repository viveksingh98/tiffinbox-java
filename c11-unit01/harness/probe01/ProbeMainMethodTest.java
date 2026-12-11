package probe01;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.UseMainMethod;

/** HARNESS (Course 11 unit 01): useMainMethod = ALWAYS on TiffinBoxApp, whose class has no main (TiffinBoxServer's has). */
@SpringBootTest(classes = TiffinBoxApp.class, useMainMethod = UseMainMethod.ALWAYS, properties = "tiffinbox.shutdown-token=not-the-real-token")
class ProbeMainMethodTest {
    @Test void starts() { }
}
