package ev18h;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.ApplicationContext;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

/** Course 11, unit 18 - LABELLED HARNESS: @AutoConfigureMockMvc (the default, filters on) and addFilters = false on a @Nested class inside it. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
@AutoConfigureMockMvc
class Ev18hFiltersTest {
    static ApplicationContext enclosing;
    @Autowired ApplicationContext ctx;
    @Autowired MockMvc mvc;

    @Test
    void f0TheDefault() throws Exception {
        enclosing = ctx;
        int s = mvc.perform(get("/customers").accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
        System.out.println("U18 FILTERS @AutoConfigureMockMvc (the default), a top-level class: anonymous GET /customers " + s);
        assertThat(s).isEqualTo(401);
    }

    @Nested
    @AutoConfigureMockMvc(addFilters = false)
    class Inside {
        @Autowired ApplicationContext ctx;
        @Autowired MockMvc mvc;

        @Test
        void f3TheNestedTestClass() throws Exception {
            int s = mvc.perform(get("/customers").accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
            System.out.println("U18 FILTERS addFilters = false on the nested test class inside a filtered class: anonymous GET /customers " + s
                    + " · the same application context as the enclosing class: " + (enclosing == null ? "the enclosing class did not run first" : String.valueOf(ctx == enclosing)));
            assertThat(s).as("the nested test class, addFilters = false: anonymous GET /customers").isEqualTo(401);   // RED #259: the measurement asserted
            assertThat(ctx).as("the nested test class's context").isSameAs(enclosing);
        }
    }
}
