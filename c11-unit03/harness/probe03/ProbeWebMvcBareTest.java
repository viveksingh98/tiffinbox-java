package probe03;

import org.junit.jupiter.api.Test;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.test.context.ContextConfiguration;
import slice.WebSlice;

/** HARNESS (Course 11 unit 03): @WebMvcTest BARE from WebSlice - the tree's own TiffinBoxWebTest's two class annotations and its property,
 *  WITHOUT its five @MockitoBeans and its @WithMockUser. Whatever happens is the row. */
@WebMvcTest(properties = "tiffinbox.shutdown-token=not-the-real-token")
@ContextConfiguration(classes = WebSlice.class)
class ProbeWebMvcBareTest {
    @Test void starts() { }
}
