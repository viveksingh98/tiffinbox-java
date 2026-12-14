package ev18h;

import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import com.tiffinbox.web.TiffinBoxApp;
import java.util.Map;
import java.util.TreeMap;
import org.junit.jupiter.api.Assumptions;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/** Course 11, unit 18 - LABELLED HARNESS: what a stranger gets on the paths a LIMIT plant opened (-Dev18.probe=path,path), asked as the GET-path sweep asks. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class Ev18hStrangerProbeTest {
    @Autowired WebApplicationContext ctx;

    @Test
    void probe() throws Exception {
        String list = System.getProperty("ev18.probe", "");
        Assumptions.assumeFalse(list.isEmpty(), "no probe paths");
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        Map<String, Integer> st = new TreeMap<>();
        for (String p : list.split(",")) {
            var req = p.startsWith("POST:")
                    ? org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post(p.substring(5)).contentType(MediaType.APPLICATION_JSON).content("{}")
                            .with(org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf())
                    : get(p);
            st.put(p.startsWith("POST:") ? "POST " + p.substring(5) + " (with csrf())" : "GET " + p, mvc.perform(req.accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus());
        }
        System.out.println("U18 PROBE a stranger's request, Accept application/json: " + st);
    }
}
