package ev12h;

import static org.hamcrest.Matchers.equalTo;
import static org.hamcrest.Matchers.is;
import static org.mockito.BDDMockito.given;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.httpBasic;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.head;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;
import java.util.Locale;
import java.util.TreeMap;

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
import org.springframework.core.env.ConfigurableEnvironment;
import org.springframework.core.env.EnumerablePropertySource;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/**
 * Course 11 unit 12 harness (package ev12h, outside com.tiffinbox: TiffinBoxApp's scan cannot reach it; not a configuration class).
 * ONE context: RANDOM_PORT + MockMvc in the same class. The two server.compression keys are THIS TEST's (the harness's), not TiffinBox's.
 * The repository is a stand-in (@MockitoBean) answering two customers. Lines start with EV12; ports, session ids and the context id are
 * printed raw here and masked by the receipt (shape asserted there).
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = {
        "tiffinbox.shutdown-token=not-the-real-token", "server.compression.enabled=true", "server.compression.min-response-size=1"})
@AutoConfigureMockMvc
class MockMvcVsSocketTest {

    @Autowired MockMvc mvc;
    @Autowired ApplicationContext ctx;
    @Autowired ConfigurableEnvironment env;
    @LocalServerPort int port;
    @MockitoBean CustomerRepository repo;
    @Value("${tiffinbox.users.asha}") String ashaPassword;

    private void stub() throws Exception {
        given(repo.findAll()).willReturn(List.of(new Customer("Ravi", 2, 120, "VEG"), new Customer("Meera", 1, 100, "VEGAN")));
    }

    private String basicValue() {
        return "Basic " + Base64.getEncoder().encodeToString(("Asha:" + ashaPassword).getBytes(StandardCharsets.UTF_8));
    }

    private String context() {
        return Integer.toHexString(System.identityHashCode(ctx));
    }

    /** One request, described once, sent both ways: the same method, path and headers. */
    record Req(String method, String path, List<String> headers) {
        String describe() {
            var names = new ArrayList<String>();
            for (int i = 0; i < headers.size(); i += 2) names.add(headers.get(i) + "=" + (headers.get(i).equals("Authorization") ? "<basic Asha>" : headers.get(i + 1)));
            return method + " " + path + " " + names;
        }
    }

    private MockHttpServletResponse viaMockMvc(Req r) throws Exception {
        MockHttpServletRequestBuilder b = r.method().equals("HEAD") ? head(r.path()) : get(r.path());
        for (int i = 0; i < r.headers().size(); i += 2) b.header(r.headers().get(i), r.headers().get(i + 1));
        return mvc.perform(b).andReturn().getResponse();
    }

    private HttpResponse<byte[]> viaSocket(Req r) throws Exception {
        var b = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + r.path())).method(r.method(), HttpRequest.BodyPublishers.noBody());
        for (int i = 0; i < r.headers().size(); i += 2) b.header(r.headers().get(i), r.headers().get(i + 1));
        try (var c = HttpClient.newBuilder().version(HttpClient.Version.HTTP_1_1).followRedirects(HttpClient.Redirect.NEVER).build()) {
            return c.send(b.build(), HttpResponse.BodyHandlers.ofByteArray());
        }
    }

    private static TreeMap<String, List<String>> headers(MockHttpServletResponse r) {
        var m = new TreeMap<String, List<String>>();
        for (String k : r.getHeaderNames()) m.put(k.toLowerCase(Locale.ROOT), r.getHeaders(k));
        return m;
    }

    private static TreeMap<String, List<String>> headers(HttpResponse<byte[]> r) {
        var m = new TreeMap<String, List<String>>();
        r.headers().map().forEach((k, v) -> { if (!k.equalsIgnoreCase("date")) m.put(k.toLowerCase(Locale.ROOT), v); });
        return m;
    }

    private void line(String row, String side, Req r, String what) {
        System.out.println("EV12 " + row + " [" + side + "] ctx=" + context() + " req=" + r.describe() + " · " + what);
    }

    // ---------------------------------------------------------------- J: JSONPath green, then each red on purpose (its own method)
    @Test
    void j0GreenJsonPath() throws Exception {
        stub();
        mvc.perform(get("/customers").with(httpBasic("Asha", ashaPassword)))
                .andExpect(jsonPath("$[0].name").value("Ravi")).andExpect(jsonPath("$.length()").value(2));
        System.out.println("EV12 J0 GREEN jsonPath(\"$[0].name\").value(\"Ravi\") · jsonPath(\"$.length()\").value(2)");
    }

    @Test
    void j1RedWrongPath() throws Exception {
        stub();
        mvc.perform(get("/customers").with(httpBasic("Asha", ashaPassword))).andExpect(jsonPath("$[0].nam").value("Ravi"));
    }

    @Test
    void j2RedIndexPastTheEnd() throws Exception {
        stub();
        mvc.perform(get("/customers").with(httpBasic("Asha", ashaPassword))).andExpect(jsonPath("$[5].name").value("Ravi"));
    }

    @Test
    void j3RedWrongValue() throws Exception {
        stub();
        mvc.perform(get("/customers").with(httpBasic("Asha", ashaPassword))).andExpect(jsonPath("$[0].name").value("Meera"));
    }

    // ---------------------------------------------------------------- K: the number 2 ($[0].mealsPerDay) against each call
    interface Call { void run() throws Exception; }

    private static void k(String label, Call c) {
        try {
            c.run();
            System.out.println("EV12 " + label + " GREEN");
        } catch (Throwable t) {
            System.out.println("EV12 " + label + " RED " + t.getClass().getName() + ": " + String.valueOf(t.getMessage()).replace("\n", " | "));
        }
    }

    @Test
    void kNumberVersusString() throws Exception {
        stub();
        var basic = httpBasic("Asha", ashaPassword);
        String p = "$[0].mealsPerDay";
        System.out.println("EV12 K0 the JSON: " + mvc.perform(get("/customers").with(basic)).andReturn().getResponse().getContentAsString());
        k("K1 value(Object) value(\"2\")", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value("2")));
        k("K2 value(Object) value(\"02\")", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value("02")));
        k("K3 value(Object) value(2)", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(2)));
        k("K4 value(Object) value(3)", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(3)));
        k("K5 value(Object) value(2L)", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(2L)));
        k("K6 value(Object) value(2.0)", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(2.0)));
        k("K7 value(Object) value(2.5)", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(2.5)));
        k("K8 value(Matcher) value(is(\"2\"))", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(is("2"))));
        k("K9 value(Matcher) value(is(2))", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(is(2))));
        k("K10 value(Matcher) value(equalTo(2))", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(equalTo(2))));
        k("K11 value(Matcher) value(equalTo(2L))", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(equalTo(2L))));
        k("K12 value(Matcher) value(equalTo(3))", () -> mvc.perform(get("/customers").with(basic)).andExpect(jsonPath(p).value(equalTo(3))));
    }

    // ---------------------------------------------------------------- D1-D4 + the control: one context, one request, both sides
    @Test
    void dMockMvcVersusTheSocket() throws Exception {
        stub();
        given(repo.monthRevenue()).willThrow(new IllegalStateException("kitchen on fire"));
        String auth = basicValue();
        // D1 the unhandled exception
        var r1 = new Req("GET", "/revenue", List.of("Authorization", auth));
        try {
            var m = viaMockMvc(r1);
            line("D1", "MockMvc", r1, "status " + m.getStatus() + " body '" + m.getContentAsString() + "'");
        } catch (Exception e) {
            line("D1", "MockMvc", r1, "THREW " + e.getClass().getName() + ": " + String.valueOf(e.getMessage()).replace("\n", " | "));
        }
        var s1 = viaSocket(r1);
        String body1 = new String(s1.body(), StandardCharsets.UTF_8);
        line("D1", "socket", r1, "status " + s1.statusCode() + " body keys " + keys(body1) + " body " + body1);
        // D2 compression: THE HARNESS's row (server.compression.enabled=true + min-response-size=1 are this test's properties)
        var r2 = new Req("GET", "/customers", List.of("Authorization", auth, "Accept-Encoding", "gzip"));
        var m2 = viaMockMvc(r2);
        var s2 = viaSocket(r2);
        line("D2", "MockMvc", r2, "harness: server.compression.enabled=" + env.getProperty("server.compression.enabled") + " min-response-size="
                + env.getProperty("server.compression.min-response-size") + " (this test's properties, not TiffinBox's) · status " + m2.getStatus()
                + " Content-Encoding " + m2.getHeader("Content-Encoding") + " body bytes " + m2.getContentAsByteArray().length);
        line("D2", "socket", r2, "harness: server.compression.enabled=" + env.getProperty("server.compression.enabled") + " min-response-size="
                + env.getProperty("server.compression.min-response-size") + " (this test's properties, not TiffinBox's) · status " + s2.statusCode()
                + " Content-Encoding " + s2.headers().firstValue("Content-Encoding").orElse("null") + " body bytes " + s2.body().length);
        // the control: security headers on D2's pair, compared by text
        var sec = List.of("cache-control", "content-security-policy", "expires", "pragma", "referrer-policy", "x-content-type-options", "x-frame-options", "x-xss-protection");
        var hm = headers(m2);
        var hs = headers(s2);
        var secM = new TreeMap<String, List<String>>();
        var secS = new TreeMap<String, List<String>>();
        for (String h : sec) { secM.put(h, hm.get(h)); secS.put(h, hs.get(h)); }
        System.out.println("EV12 C1 security headers compared (" + sec.size() + " names " + sec + ") on D2's pair · MockMvc " + secM + " · socket " + secS
                + " · equal by text: " + (secM.toString().equals(secS.toString()) ? "yes" : "no"));
        var onlyS = new ArrayList<String>(hs.keySet()); onlyS.removeAll(hm.keySet());
        var onlyM = new ArrayList<String>(hm.keySet()); onlyM.removeAll(hs.keySet());
        System.out.println("EV12 C2 header names on D2's pair that DO differ · only on the socket " + onlyS + " · only on MockMvc " + onlyM);
        // D3 the session cookie and Location on an anonymous page that saves the request
        var r3 = new Req("GET", "/dashboard", List.of("Accept", "text/html"));
        var m3 = viaMockMvc(r3);
        var s3 = viaSocket(r3);
        line("D3", "MockMvc", r3, "status " + m3.getStatus() + " Location " + m3.getHeader("Location") + " Set-Cookie " + m3.getHeaders("Set-Cookie") + " cookies " + m3.getCookies().length);
        line("D3", "socket", r3, "status " + s3.statusCode() + " Location " + s3.headers().firstValue("Location").orElse("null") + " Set-Cookie " + s3.headers().allValues("Set-Cookie"));
        String src = "absent";
        for (var ps : env.getPropertySources()) {
            if (ps instanceof EnumerablePropertySource<?> e && e.containsProperty("server.servlet.session.cookie.same-site")) { src = ps.getName(); break; }
        }
        System.out.println("EV12 D3S server.servlet.session.cookie.same-site = " + env.getProperty("server.servlet.session.cookie.same-site") + " · first property source holding it: " + src);
        // D4 HEAD
        var r4 = new Req("HEAD", "/customers", List.of("Authorization", auth));
        var m4 = viaMockMvc(r4);
        var s4 = viaSocket(r4);
        line("D4", "MockMvc", r4, "status " + m4.getStatus() + " body bytes " + m4.getContentAsByteArray().length + " Content-Length " + m4.getHeader("Content-Length"));
        line("D4", "socket", r4, "status " + s4.statusCode() + " body bytes " + s4.body().length + " Content-Length " + s4.headers().firstValue("Content-Length").orElse("null"));
    }

    private static List<String> keys(String json) {
        var out = new ArrayList<String>();
        var m = java.util.regex.Pattern.compile("\"([a-zA-Z]+)\":").matcher(json);
        while (m.find()) out.add(m.group(1));
        return out;
    }
}
