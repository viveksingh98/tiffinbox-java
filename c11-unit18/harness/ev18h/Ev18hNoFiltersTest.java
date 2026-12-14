package ev18h;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import com.tiffinbox.web.CustomerDirectory;
import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

/** Course 11, unit 18 - LABELLED HARNESS: addFilters = false on a top-level class, and what it leaves on (method security). */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
@AutoConfigureMockMvc(addFilters = false)
class Ev18hNoFiltersTest {
    @Autowired MockMvc mvc;
    @Autowired CustomerDirectory directory;

    @Test
    void f1TopLevel() throws Exception {
        int s = mvc.perform(get("/customers").accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
        System.out.println("U18 FILTERS addFilters = false, a top-level class: anonymous GET /customers " + s);
        assertThat(s).isEqualTo(200);
    }

    @Test
    void f2MethodSecurityStaysOn() {
        Throwable t = null;
        int rows = -1;
        try { rows = directory.visibleCustomers().size(); } catch (Throwable e) { t = e; }
        System.out.println("U18 FILTERS addFilters = false: CustomerDirectory.visibleCustomers() (its @PostFilter) with nobody signed in: "
                + (t == null ? "returned " + rows + " rows" : "threw " + t.getClass().getName() + ": " + t.getMessage()
                + " · its cause " + (t.getCause() == null ? "none" : t.getCause().getClass().getName())));
        assertThat(t).as("the @PostFilter still evaluated").isInstanceOf(IllegalArgumentException.class);
    }
}
