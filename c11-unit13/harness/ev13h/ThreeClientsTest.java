package ev13h;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.is;
import static org.mockito.BDDMockito.given;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.httpBasic;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.io.File;
import java.util.Arrays;
import java.util.List;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerRepository;
import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.resttestclient.TestRestTemplate;
import org.springframework.boot.resttestclient.autoconfigure.AutoConfigureRestTestClient;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.ApplicationContext;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultMatcher;
import org.springframework.test.web.servlet.assertj.MockMvcTester;
import org.springframework.test.web.servlet.client.RestTestClient;

/**
 * Course 11 unit 13 harness (package ev13h, outside com.tiffinbox: TiffinBoxApp's scan cannot reach it; not a configuration class).
 * ONE context (RANDOM_PORT): MockMvc, MockMvcTester, RestTestClient bound to the running server (@AutoConfigureRestTestClient, the anchor's
 * form) and RestTestClient bound to MockMvc (RestTestClient.bindTo(mvc)). The repository is a stand-in answering two customers. Each red is
 * its own test method, failing on purpose; Surefire's summary line is the receipt. Lines start with EV13; ports and the context id are
 * printed raw and masked by the receipt.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
@AutoConfigureMockMvc
@AutoConfigureRestTestClient
class ThreeClientsTest {

    @Autowired MockMvc mvc;
    @Autowired MockMvcTester tester;
    @Autowired RestTestClient server;
    @Autowired ApplicationContext ctx;
    @MockitoBean CustomerRepository repo;
    @Value("${tiffinbox.users.asha}") String ashaPassword;

    interface Call { void run() throws Exception; }

    private void stub() throws Exception {
        given(repo.findAll()).willReturn(List.of(new Customer("Ravi", 2, 120, "VEG"), new Customer("Meera", 1, 100, "VEGAN")));
    }

    private RestTestClient boundToMockMvc() { return RestTestClient.bindTo(mvc).build(); }

    private void mvcExpect(ResultMatcher m) throws Exception { mvc.perform(get("/customers").with(httpBasic("Asha", ashaPassword))).andExpect(m); }

    private org.springframework.test.web.servlet.assertj.MvcTestResult testerGet() { return tester.get().uri("/customers").with(httpBasic("Asha", ashaPassword)).exchange(); }

    private RestTestClient.BodyContentSpec rtc(RestTestClient c) {
        return c.get().uri("/customers").headers(h -> h.setBasicAuth("Asha", ashaPassword)).exchange().expectBody();
    }

    private static String jar(Class<?> c) {
        var src = c.getProtectionDomain().getCodeSource();
        return src == null ? "(no code source)" : new File(src.getLocation().getPath()).getName();
    }

    private static void k(String id, String client, String call, Call c) {
        try { c.run(); System.out.println("EV13 " + id + " [" + client + "] " + call + " GREEN"); }
        catch (Throwable t) { System.out.println("EV13 " + id + " [" + client + "] " + call + " RED " + t.getClass().getName() + ": " + String.valueOf(t.getMessage()).strip().replace("\n", " | ")); }
    }

    // ---------------------------------------------------------------- the green baseline + the class lookups (printed, read not typed)
    @Test
    void a0GreenAndClassLookup() throws Exception {
        stub();
        mvcExpect(jsonPath("$[0].name").value("Ravi"));
        assertThat(testerGet()).hasStatusOk().bodyJson().extractingPath("$[0].name").isEqualTo("Ravi");
        rtc(server).jsonPath("$[0].name").isEqualTo("Ravi");
        rtc(boundToMockMvc()).jsonPath("$[0].name").isEqualTo("Ravi");
        System.out.println("EV13 G0 GREEN $[0].name Ravi, status 200: MockMvc · MockMvcTester · RestTestClient (server) · RestTestClient (MockMvc)");
        for (Class<?> c : new Class<?>[] {MockMvc.class, MockMvcTester.class, RestTestClient.class, TestRestTemplate.class})
            System.out.println("EV13 CLASS " + c.getName() + " from " + jar(c));
        var ws = ctx.getClass().getMethod("getWebServer").invoke(ctx);
        System.out.println("EV13 SERVER context " + ctx.getClass().getSimpleName() + " · started web server " + ws.getClass().getName() + " ctx=" + Integer.toHexString(System.identityHashCode(ctx)));
        var viaServer = server.get().uri("/customers").headers(h -> h.setBasicAuth("Asha", ashaPassword)).exchange().returnResult(String.class);
        var viaMock = boundToMockMvc().get().uri("/customers").headers(h -> h.setBasicAuth("Asha", ashaPassword)).exchange().returnResult(String.class);
        System.out.println("EV13 BIND RestTestClient (server, @AutoConfigureRestTestClient) bean " + server.getClass().getName() + " · request URL " + viaServer.getUrl());
        System.out.println("EV13 BIND RestTestClient (RestTestClient.bindTo(mvc)) " + boundToMockMvc().getClass().getName() + " · request URL " + viaMock.getUrl());
        var bindings = Arrays.stream(RestTestClient.class.getMethods()).filter(m -> java.lang.reflect.Modifier.isStatic(m.getModifiers()) && m.getName().startsWith("bindTo"))
                .map(m -> m.getName() + "(" + String.join(", ", Arrays.stream(m.getParameterTypes()).map(Class::getSimpleName).toList()) + ")").sorted().distinct().toList();
        System.out.println("EV13 BINDINGS RestTestClient's static bindTo… methods: " + bindings);
        var jp = Arrays.stream(org.springframework.test.web.support.AbstractJsonPathAssertions.class.getMethods())
                .filter(m -> m.getDeclaringClass() == org.springframework.test.web.support.AbstractJsonPathAssertions.class && (m.getName().equals("isEqualTo") || m.getName().equals("value")))
                .map(m -> m.getName() + "(" + String.join(", ", Arrays.stream(m.getParameterTypes()).map(Class::getSimpleName).toList()) + ")").sorted().distinct().toList();
        System.out.println("EV13 JSONPATH RestTestClient's jsonPath(…) isEqualTo / value overloads: " + jp + " · a Matcher overload: " + jp.stream().anyMatch(s -> s.contains("Matcher")));
        var tv = Arrays.stream(org.springframework.test.json.AbstractJsonValueAssert.class.getMethods())
                .filter(m -> m.getName().equals("asNumber") || m.getName().equals("convertTo") || m.getName().equals("asString"))
                .map(m -> m.getName() + "(" + String.join(", ", Arrays.stream(m.getParameterTypes()).map(Class::getSimpleName).toList()) + ")").sorted().distinct().toList();
        System.out.println("EV13 TYPED MockMvcTester's extractingPath(…) typed forms: " + tv);
    }

    // ---------------------------------------------------------------- T: TestRestTemplate with NO auto-configuration (this tree's class path)
    @Test
    void t0TestRestTemplateWithNone() {
        System.out.println("EV13 T0 [TestRestTemplate, set-up: no auto-configuration named; this tree's class path] context " + ctx.getClass().getSimpleName()
                + " · TestRestTemplate beans " + ctx.getBeanNamesForType(TestRestTemplate.class).length);
        try { ctx.getBean(TestRestTemplate.class); System.out.println("EV13 T0b [TestRestTemplate, set-up: none] a bean"); }
        catch (Throwable t) { System.out.println("EV13 T0b [TestRestTemplate, set-up: no auto-configuration named; this tree's class path] " + t.getClass().getName() + ": " + t.getMessage()); }
    }

    // ---------------------------------------------------------------- K: the number 2 ($[0].mealsPerDay), each call its own row
    @Test
    void kNumberVersusString() throws Exception {
        stub();
        System.out.println("EV13 K0 the JSON: " + mvc.perform(get("/customers").with(httpBasic("Asha", ashaPassword))).andReturn().getResponse().getContentAsString());
        k("K01", "MockMvc", "jsonPath(\"$[0].mealsPerDay\").value(\"2\")", () -> mvcExpect(jsonPath("$[0].mealsPerDay").value("2")));
        k("K02", "MockMvc", "jsonPath(\"$[0].mealsPerDay\").value(\"02\")", () -> mvcExpect(jsonPath("$[0].mealsPerDay").value("02")));
        k("K03", "MockMvc", "jsonPath(\"$[0].mealsPerDay\").value(2)", () -> mvcExpect(jsonPath("$[0].mealsPerDay").value(2)));
        k("K04", "MockMvc", "jsonPath(\"$[0].mealsPerDay\").value(3)", () -> mvcExpect(jsonPath("$[0].mealsPerDay").value(3)));
        k("K05", "MockMvc", "jsonPath(\"$[0].mealsPerDay\").value(2L)", () -> mvcExpect(jsonPath("$[0].mealsPerDay").value(2L)));
        k("K06", "MockMvc", "jsonPath(\"$[0].name\").value(2)", () -> mvcExpect(jsonPath("$[0].name").value(2)));
        k("K07", "MockMvc", "jsonPath(\"$[0].mealsPerDay\").value(2.0)", () -> mvcExpect(jsonPath("$[0].mealsPerDay").value(2.0)));
        k("K08", "MockMvc", "jsonPath(\"$[0].mealsPerDay\").value(is(\"2\"))", () -> mvcExpect(jsonPath("$[0].mealsPerDay").value(is("2"))));
        k("K09", "MockMvc", "jsonPath(\"$[0].mealsPerDay\").value(is(2))", () -> mvcExpect(jsonPath("$[0].mealsPerDay").value(is(2))));
        k("K10", "MockMvcTester", "extractingPath(\"$[0].mealsPerDay\").isEqualTo(\"2\")", () -> assertThat(testerGet()).bodyJson().extractingPath("$[0].mealsPerDay").isEqualTo("2"));
        k("K11", "MockMvcTester", "extractingPath(\"$[0].mealsPerDay\").isEqualTo(2)", () -> assertThat(testerGet()).bodyJson().extractingPath("$[0].mealsPerDay").isEqualTo(2));
        k("K12", "MockMvcTester", "extractingPath(\"$[0].mealsPerDay\").isEqualTo(3)", () -> assertThat(testerGet()).bodyJson().extractingPath("$[0].mealsPerDay").isEqualTo(3));
        k("K13", "MockMvcTester", "extractingPath(\"$[0].mealsPerDay\").isEqualTo(2L)", () -> assertThat(testerGet()).bodyJson().extractingPath("$[0].mealsPerDay").isEqualTo(2L));
        k("K14", "MockMvcTester", "extractingPath(\"$[0].mealsPerDay\").asNumber().isEqualTo(2)", () -> assertThat(testerGet()).bodyJson().extractingPath("$[0].mealsPerDay").asNumber().isEqualTo(2));
        k("K15", "MockMvcTester", "extractingPath(\"$[0].mealsPerDay\").asString().isEqualTo(\"2\")", () -> assertThat(testerGet()).bodyJson().extractingPath("$[0].mealsPerDay").asString().isEqualTo("2"));
        k("K16", "MockMvcTester", "extractingPath(\"$[0].mealsPerDay\").convertTo(Integer.class).isEqualTo(2)", () -> assertThat(testerGet()).bodyJson().extractingPath("$[0].mealsPerDay").convertTo(Integer.class).isEqualTo(2));
        k("K17", "MockMvcTester", "extractingPath(\"$[0].mealsPerDay\").convertTo(String.class).isEqualTo(\"2\")", () -> assertThat(testerGet()).bodyJson().extractingPath("$[0].mealsPerDay").convertTo(String.class).isEqualTo("2"));
        k("K18", "RestTestClient server", "jsonPath(\"$[0].mealsPerDay\").isEqualTo(\"2\")", () -> rtc(server).jsonPath("$[0].mealsPerDay").isEqualTo("2"));
        k("K19", "RestTestClient server", "jsonPath(\"$[0].mealsPerDay\").isEqualTo(\"02\")", () -> rtc(server).jsonPath("$[0].mealsPerDay").isEqualTo("02"));
        k("K20", "RestTestClient server", "jsonPath(\"$[0].mealsPerDay\").isEqualTo(2)", () -> rtc(server).jsonPath("$[0].mealsPerDay").isEqualTo(2));
        k("K21", "RestTestClient server", "jsonPath(\"$[0].mealsPerDay\").isEqualTo(3)", () -> rtc(server).jsonPath("$[0].mealsPerDay").isEqualTo(3));
        k("K22", "RestTestClient server", "jsonPath(\"$[0].mealsPerDay\").isNumber()", () -> rtc(server).jsonPath("$[0].mealsPerDay").isNumber());
        k("K23", "RestTestClient server", "jsonPath(\"$[0].mealsPerDay\").value(Integer.class, v -> assertThat(v).isEqualTo(2))", () -> rtc(server).jsonPath("$[0].mealsPerDay").value(Integer.class, v -> assertThat(v).isEqualTo(2)));
        k("K24", "RestTestClient MockMvc", "jsonPath(\"$[0].mealsPerDay\").isEqualTo(\"2\")", () -> rtc(boundToMockMvc()).jsonPath("$[0].mealsPerDay").isEqualTo("2"));
        k("K25", "RestTestClient MockMvc", "jsonPath(\"$[0].mealsPerDay\").isEqualTo(\"02\")", () -> rtc(boundToMockMvc()).jsonPath("$[0].mealsPerDay").isEqualTo("02"));
    }

    // ---------------------------------------------------------------- A: the wrong value, each client its own red method
    @Test void a1MockMvcWrongValue() throws Exception { stub(); mvcExpect(jsonPath("$[0].name").value("Meera")); }
    @Test void a2MockMvcTesterWrongValue() throws Exception { stub(); assertThat(testerGet()).bodyJson().extractingPath("$[0].name").isEqualTo("Meera"); }
    @Test void a3RestTestClientServerWrongValue() throws Exception { stub(); rtc(server).jsonPath("$[0].name").isEqualTo("Meera"); }
    @Test void a4RestTestClientMockMvcWrongValue() throws Exception { stub(); rtc(boundToMockMvc()).jsonPath("$[0].name").isEqualTo("Meera"); }
    // ---------------------------------------------------------------- B: the wrong path
    @Test void b1MockMvcWrongPath() throws Exception { stub(); mvcExpect(jsonPath("$[0].nam").value("Ravi")); }
    @Test void b2MockMvcTesterWrongPath() throws Exception { stub(); assertThat(testerGet()).bodyJson().extractingPath("$[0].nam").isEqualTo("Ravi"); }
    @Test void b3RestTestClientServerWrongPath() throws Exception { stub(); rtc(server).jsonPath("$[0].nam").isEqualTo("Ravi"); }
    @Test void b4RestTestClientMockMvcWrongPath() throws Exception { stub(); rtc(boundToMockMvc()).jsonPath("$[0].nam").isEqualTo("Ravi"); }
    // ---------------------------------------------------------------- C: the wrong status (201 expected, 200 answered)
    @Test void c1MockMvcWrongStatus() throws Exception { stub(); mvcExpect(status().isCreated()); }
    @Test void c2MockMvcTesterWrongStatus() throws Exception { stub(); assertThat(testerGet()).hasStatus(201); }
    @Test void c3RestTestClientServerWrongStatus() throws Exception { stub(); server.get().uri("/customers").headers(h -> h.setBasicAuth("Asha", ashaPassword)).exchange().expectStatus().isEqualTo(201); }
    @Test void c4RestTestClientMockMvcWrongStatus() throws Exception { stub(); boundToMockMvc().get().uri("/customers").headers(h -> h.setBasicAuth("Asha", ashaPassword)).exchange().expectStatus().isEqualTo(201); }
}
