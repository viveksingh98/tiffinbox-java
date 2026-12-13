package ev13h;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.BDDMockito.given;

import java.io.File;
import java.util.List;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerRepository;
import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.ApplicationContext;
import org.springframework.http.client.reactive.JdkClientHttpConnector;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.reactive.server.WebTestClient;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.client.MockMvcWebTestClient;
import org.springframework.test.web.servlet.client.RestTestClient;

/**
 * Course 11 unit 13 harness: WebTestClient at the pin, nothing added to the build. It compiles (the classes are in spring-test / spring-web);
 * w1 / w2 fail when run, on purpose; w3 is the servlet twin (RestTestClient bound to the same server) with the SAME assertion, green.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
@AutoConfigureMockMvc
class WebTestClientAtThePinTest {
    @Autowired MockMvc mvc;
    @Autowired ApplicationContext ctx;
    @LocalServerPort int port;
    @MockitoBean CustomerRepository repo;
    @Value("${tiffinbox.users.asha}") String ashaPassword;

    private void stub() throws Exception { given(repo.findAll()).willReturn(List.of(new Customer("Ravi", 2, 120, "VEG"), new Customer("Meera", 1, 100, "VEGAN"))); }

    private static String jar(Class<?> c) { var s = c.getProtectionDomain().getCodeSource(); return s == null ? "(no code source)" : new File(s.getLocation().getPath()).getName(); }

    @Test
    void w0ClassLookup() {
        for (Class<?> c : new Class<?>[] {WebTestClient.class, MockMvcWebTestClient.class, JdkClientHttpConnector.class, RestTestClient.class})
            System.out.println("EV13 W0 CLASS " + c.getName() + " from " + jar(c));
        String cp = System.getProperty("surefire.test.class.path", "");
        long all = cp.isEmpty() ? -1 : cp.split(File.pathSeparator).length;
        long webflux = cp.isEmpty() ? -1 : java.util.Arrays.stream(cp.split(File.pathSeparator)).filter(e -> new File(e).getName().startsWith("spring-webflux")).count();
        System.out.println("EV13 W0 CLASSPATH Surefire's test class path (surefire.test.class.path): " + all + " entries · spring-webflux jars " + webflux);
        String reactive;
        try { Class.forName("org.springframework.web.reactive.function.client.WebClient"); reactive = "found"; }
        catch (ClassNotFoundException e) { reactive = "ClassNotFoundException"; }
        System.out.println("EV13 W0 Class.forName(\"org.springframework.web.reactive.function.client.WebClient\"): " + reactive
                + " · context " + ctx.getClass().getSimpleName() + " · WebTestClient beans " + ctx.getBeanNamesForType(WebTestClient.class).length);
    }

    @Test
    void w1WebTestClientBoundToServer() throws Exception {
        stub();
        WebTestClient.bindToServer(new JdkClientHttpConnector()).baseUrl("http://127.0.0.1:" + port).build()
                .get().uri("/customers").headers(h -> h.setBasicAuth("Asha", ashaPassword)).exchange().expectBody().jsonPath("$[0].name").isEqualTo("Ravi");
    }

    @Test
    void w2MockMvcWebTestClient() throws Exception {
        stub();
        MockMvcWebTestClient.bindTo(mvc).build()
                .get().uri("/customers").headers(h -> h.setBasicAuth("Asha", ashaPassword)).exchange().expectBody().jsonPath("$[0].name").isEqualTo("Ravi");
    }

    @Test
    void w3RestTestClientTheServletTwin() throws Exception {
        stub();
        RestTestClient.bindToServer().baseUrl("http://127.0.0.1:" + port).build()
                .get().uri("/customers").headers(h -> h.setBasicAuth("Asha", ashaPassword)).exchange().expectBody().jsonPath("$[0].name").isEqualTo("Ravi");
        System.out.println("EV13 W3 GREEN [RestTestClient, bindToServer] the same assertion jsonPath(\"$[0].name\").isEqualTo(\"Ravi\")");
    }
}
