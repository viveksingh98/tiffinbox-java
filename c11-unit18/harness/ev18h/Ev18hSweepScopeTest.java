package ev18h;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.user;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import com.tiffinbox.web.TiffinBoxApp;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.util.Arrays;
import java.util.Map;
import java.util.Set;
import java.util.SortedSet;
import java.util.TreeMap;
import java.util.TreeSet;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContext;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.test.context.support.WithSecurityContext;
import org.springframework.security.test.context.support.WithSecurityContextFactory;
import org.springframework.security.test.context.support.WithUserDetails;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.RequestMethod;
import org.springframework.web.context.WebApplicationContext;
import org.springframework.web.servlet.mvc.method.RequestMappingInfo;
import org.springframework.web.servlet.mvc.method.annotation.RequestMappingHandlerMapping;

/**
 * Course 11, unit 18 - LABELLED HARNESS (never shipped in the anchor): on the shared key (the same @SpringBootTest line as
 * @TiffinBoxSpringTest). The GET-path sweep's scope (the Accept header its request sends, READ from the request; the same paths as a browser
 * asks them), the path templates signed in, @WithUserDetails on TiffinBox's users, a custom @WithSecurityContext annotation, and S11.39's check.
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class Ev18hSweepScopeTest {

    @Retention(RetentionPolicy.RUNTIME)
    @WithSecurityContext(factory = TiffinBoxUserFactory.class)
    @interface WithTiffinBoxUser { String name(); String authority(); }

    static class TiffinBoxUserFactory implements WithSecurityContextFactory<WithTiffinBoxUser> {
        @Override public SecurityContext createSecurityContext(WithTiffinBoxUser a) {
            SecurityContext c = SecurityContextHolder.createEmptyContext();
            c.setAuthentication(UsernamePasswordAuthenticationToken.authenticated(a.name(), null, AuthorityUtils.createAuthorityList(a.authority())));
            return c;
        }
    }

    @Autowired WebApplicationContext ctx;
    @Autowired @Qualifier("requestMappingHandlerMapping") RequestMappingHandlerMapping mappings;

    private MockMvc mvc() { return MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build(); }

    private SortedSet<String> paths() {
        SortedSet<String> paths = new TreeSet<>();
        for (RequestMappingInfo info : mappings.getHandlerMethods().keySet()) {
            Set<RequestMethod> m = info.getMethodsCondition().getMethods();
            if (!m.isEmpty() && !m.contains(RequestMethod.GET)) continue;
            paths.addAll(info.getPatternValues());
        }
        return paths;
    }

    private static String asked(String p) { return p.replaceAll("\\{[^}]+}", "x"); }

    @Test
    void a1TheSweepsRequestAsSent() throws Exception {
        SortedSet<String> paths = paths();
        Map<Integer, Integer> tally = new TreeMap<>();
        SortedSet<String> accepts = new TreeSet<>();
        for (String p : paths) {
            MvcResult r = mvc().perform(get(asked(p)).accept(MediaType.APPLICATION_JSON)).andReturn();
            accepts.add(String.valueOf(r.getRequest().getHeader("Accept")));
            tally.merge(r.getResponse().getStatus(), 1, Integer::sum);
        }
        System.out.println("U18 SCOPE the GET-path sweep's request, accept(MediaType.APPLICATION_JSON) - the Accept header READ from the sent request: "
                + accepts + " · distinct GET paths " + paths.size() + " · status tally " + tally);
        assertThat(tally).as("the sweep's request: status tally").containsOnlyKeys(401);
    }

    @Test
    void a2TheSamePathsAsABrowserAsks() throws Exception {
        SortedSet<String> paths = paths();
        Map<Integer, Integer> tally = new TreeMap<>();
        Map<String, Integer> where = new TreeMap<>();
        for (String p : paths) {
            MockHttpServletRequestBuilder b = get(asked(p)).accept(MediaType.TEXT_HTML);
            MvcResult r = mvc().perform(b).andReturn();
            tally.merge(r.getResponse().getStatus(), 1, Integer::sum);
            where.merge(String.valueOf(r.getResponse().getHeader("Location")), 1, Integer::sum);
        }
        System.out.println("U18 SCOPE the same paths with Accept: text/html (a browser's request) - distinct GET paths " + paths.size()
                + " · status tally " + tally + " · Location " + where);
        assertThat(tally).as("a browser's request: status tally").containsOnlyKeys(302);
    }

    @Test
    void a3TemplatesSignedIn() throws Exception {
        SortedSet<String> paths = paths();
        long templ = paths.stream().filter(p -> p.contains("{")).count();
        long odd = paths.stream().filter(p -> p.contains("*") || p.matches(".*\\{[^}]*:.*")).count();
        Map<String, String> t = new TreeMap<>();
        int signed401 = 0;
        for (String p : paths) {
            int anon = mvc().perform(get(asked(p)).accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
            int owner = mvc().perform(get(asked(p)).accept(MediaType.APPLICATION_JSON).with(user("Asha").authorities(new SimpleGrantedAuthority("OWNER"))))
                    .andReturn().getResponse().getStatus();
            if (owner == 401) signed401++;
            if (p.contains("{")) t.put(p + " as " + asked(p), anon + " -> " + owner);
        }
        System.out.println("U18 TEMPLATES distinct GET paths " + paths.size() + " · with a {variable} " + templ + " · with * or a {name:regex} " + odd
                + " · signed in as user(Asha) with OWNER, paths answering 401: " + signed401);
        t.forEach((k, v) -> System.out.println("U18 TEMPLATES " + k + ": anonymous -> user(Asha) OWNER " + v));
        assertThat(signed401).as("paths answering 401 signed in").isZero();
    }

    private int customers() throws Exception {
        return mvc().perform(get("/customers").accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
    }

    private static String who() {
        var a = SecurityContextHolder.getContext().getAuthentication();
        return a == null ? "no authentication" : "principal " + a.getName() + " · authorities " + a.getAuthorities()
                + " · a user from the users table " + (a.getPrincipal() instanceof org.springframework.security.core.userdetails.UserDetails);
    }

    @Test @WithUserDetails("Asha")
    void w1Asha() throws Exception { String w = who(); int s = customers(); System.out.println("U18 WITHUSERDETAILS @WithUserDetails(\"Asha\"): GET /customers " + s + " · " + w); assertThat(s).isEqualTo(200); }

    @Test @WithUserDetails("Ravi")
    void w2Ravi() throws Exception { String w = who(); int s = customers(); System.out.println("U18 WITHUSERDETAILS @WithUserDetails(\"Ravi\"): GET /customers " + s + " · " + w); assertThat(s).isEqualTo(403); }

    @Test
    void w3WhichUserDetailsService() {
        String[] names = ctx.getBeanNamesForType(UserDetailsService.class);
        System.out.println("U18 WITHUSERDETAILS UserDetailsService beans in TiffinBoxApp's context: " + Arrays.toString(names) + " · class "
                + (names.length == 1 ? ctx.getBean(names[0]).getClass().getName() : "n/a"));
        assertThat(names).hasSize(1);
    }

    @Test @WithTiffinBoxUser(name = "Asha", authority = "OWNER")
    void c1Owner() throws Exception { String w = who(); int s = customers(); System.out.println("U18 CUSTOM @WithTiffinBoxUser(Asha, OWNER): GET /customers " + s + " · " + w); assertThat(s).isEqualTo(200); }

    @Test @WithTiffinBoxUser(name = "Ravi", authority = "CUSTOMER")
    void c2Customer() throws Exception { String w = who(); int s = customers(); System.out.println("U18 CUSTOM @WithTiffinBoxUser(Ravi, CUSTOMER): GET /customers " + s + " · " + w); assertThat(s).isEqualTo(403); }

    @Test @WithTiffinBoxUser(name = "Nobody", authority = "OWNER")
    void c3NameTheTableLacks() throws Exception { String w = who(); int s = customers(); System.out.println("U18 CUSTOM @WithTiffinBoxUser(Nobody, OWNER), a name the users table lacks: GET /customers " + s + " · " + w); assertThat(s).isEqualTo(200); }

    @Test
    void s1ScanCheck() {
        long n = Arrays.stream(ctx.getBeanDefinitionNames()).map(ctx::getType)
                .filter(t -> t != null && t.getName().matches(".*(Ev18|GetPathSweep|WithTiffinBoxUser|TiffinBoxUserFactory|Scanned).*")).count();
        System.out.println("U18 SCAN beans of a unit-18 test class in TiffinBoxApp's context " + n);
        assertThat(n).isZero();
    }
}
