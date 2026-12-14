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
    @Autowired UserDetailsService users;

    private MockMvc mvc() { return MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build(); }

    /** The GET-path sweep's derivation, as shipped (EV18d): every handler-method mapping bean of the context. */
    private SortedSet<String> paths() {
        SortedSet<String> paths = new TreeSet<>();
        for (org.springframework.web.servlet.HandlerMapping hm : ctx.getBeansOfType(org.springframework.web.servlet.HandlerMapping.class).values()) {
            if (!(hm instanceof org.springframework.web.servlet.mvc.method.RequestMappingInfoHandlerMapping methods)) continue;
            for (RequestMappingInfo info : methods.getHandlerMethods().keySet()) {
                Set<RequestMethod> m = info.getMethodsCondition().getMethods();
                if (!m.isEmpty() && !m.contains(RequestMethod.GET)) continue;
                paths.addAll(info.getPatternValues());
            }
        }
        return paths;
    }

    private static String asked(String p) { return p.replaceAll("\\{[^}]+}", "x").replace("**", "x").replace("*", "x"); }

    /** The two paths the shipped allow-list names (open on purpose in TiffinBoxSecurity). */
    static final Set<String> OPEN = Set.of("/actuator/health", "/actuator/health/**");

    @Test
    void a1TheSweepsRequestAsSent() throws Exception {
        SortedSet<String> paths = paths();
        Map<Integer, Integer> tally = new TreeMap<>();
        Map<String, Integer> open = new TreeMap<>();
        SortedSet<String> accepts = new TreeSet<>();
        for (String p : paths) {
            MvcResult r = mvc().perform(get(asked(p)).accept(MediaType.APPLICATION_JSON)).andReturn();
            accepts.add(String.valueOf(r.getRequest().getHeader("Accept")));
            if (OPEN.contains(p)) open.put(p, r.getResponse().getStatus()); else tally.merge(r.getResponse().getStatus(), 1, Integer::sum);
        }
        System.out.println("U18 SCOPE the GET-path sweep's request, accept(MediaType.APPLICATION_JSON) - the Accept header READ from the sent request: "
                + accepts + " · distinct GET paths " + paths.size() + " · the " + (paths.size() - open.size()) + " the allow-list does not name: status tally " + tally + " · the allow-listed: " + open);
        assertThat(tally).as("the sweep's request: status tally").containsOnlyKeys(401);
    }

    @Test
    void a2TheSamePathsAsABrowserAsks() throws Exception {
        SortedSet<String> paths = paths();
        Map<Integer, Integer> tally = new TreeMap<>();
        Map<String, Integer> where = new TreeMap<>();
        Map<String, Integer> open = new TreeMap<>();
        for (String p : paths) {
            MvcResult r = mvc().perform(get(asked(p)).accept(MediaType.TEXT_HTML)).andReturn();
            if (OPEN.contains(p)) { open.put(p, r.getResponse().getStatus()); continue; }
            tally.merge(r.getResponse().getStatus(), 1, Integer::sum);
            where.merge(String.valueOf(r.getResponse().getHeader("Location")), 1, Integer::sum);
        }
        System.out.println("U18 SCOPE the same paths with Accept: text/html (a browser's request) - the " + (paths.size() - open.size())
                + " the allow-list does not name: status tally " + tally + " · Location " + where + " · the allow-listed: " + open);
        assertThat(tally).as("a browser's request: status tally").containsOnlyKeys(302);
    }

    @Test
    void a3TemplatesSignedIn() throws Exception {
        SortedSet<String> paths = paths();
        long templ = paths.stream().filter(p -> p.contains("{")).count();
        long wild = paths.stream().filter(p -> p.contains("*")).count();
        long regex = paths.stream().filter(p -> p.matches(".*\\{[^}]*:.*")).count();
        Map<String, String> t = new TreeMap<>();
        SortedSet<String> signed401 = new TreeSet<>();
        int templ401 = 0;
        for (String p : paths) {
            int anon = mvc().perform(get(asked(p)).accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
            int owner = mvc().perform(get(asked(p)).accept(MediaType.APPLICATION_JSON).with(user("Asha").authorities(new SimpleGrantedAuthority("OWNER"))))
                    .andReturn().getResponse().getStatus();
            if (owner == 401) signed401.add(p);
            if (p.contains("{") && owner == 401) templ401++;
            if (p.contains("{") || p.contains("*")) t.put(p + " as " + asked(p), anon + " -> " + owner);
        }
        System.out.println("U18 TEMPLATES distinct GET paths " + paths.size() + " · with a {variable} " + templ + " · with a wildcard " + wild + " · with a {name:regex} " + regex
                + " · signed in as user(Asha) with OWNER, the paths with a {variable} answering 401: " + templ401 + " · every path still answering 401 signed in so: " + signed401);
        t.forEach((k, v) -> System.out.println("U18 TEMPLATES " + k + ": anonymous -> user(Asha) OWNER " + v));
        assertThat(templ401).as("paths with a variable answering 401 signed in").isZero();
    }

    private int customers() throws Exception {
        return mvc().perform(get("/customers").accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
    }

    /** Two facts (RED #257): does the users table hold the name, and IS the principal the table's user (name, stored hash, authorities). */
    private String who() {
        var a = SecurityContextHolder.getContext().getAuthentication();
        if (a == null) return "no authentication";
        org.springframework.security.core.userdetails.UserDetails t = null;
        try { t = users.loadUserByUsername(a.getName()); } catch (org.springframework.security.core.userdetails.UsernameNotFoundException e) { t = null; }
        boolean same = t != null && a.getPrincipal() instanceof org.springframework.security.core.userdetails.UserDetails p
                && p.getUsername().equals(t.getUsername()) && java.util.Objects.equals(p.getPassword(), t.getPassword())
                && new java.util.HashSet<>(p.getAuthorities()).equals(new java.util.HashSet<>(t.getAuthorities()));
        return "principal " + a.getName() + " · authorities " + a.getAuthorities() + " · principal class " + a.getPrincipal().getClass().getSimpleName()
                + " · the users table holds that name: " + (t != null) + " · the principal is the users table's user: " + same;
    }
    private boolean tableProof() { return who().endsWith("the principal is the users table's user: true"); }

    @Test @WithUserDetails("Asha")
    void w1Asha() throws Exception { String w = who(); int s = customers(); System.out.println("U18 WITHUSERDETAILS @WithUserDetails(\"Asha\"): GET /customers " + s + " · " + w); assertThat(s).isEqualTo(200); assertThat(w).endsWith("the principal is the users table's user: true"); }

    @Test @WithUserDetails("Ravi")
    void w2Ravi() throws Exception { String w = who(); int s = customers(); System.out.println("U18 WITHUSERDETAILS @WithUserDetails(\"Ravi\"): GET /customers " + s + " · " + w); assertThat(s).isEqualTo(403); assertThat(w).endsWith("the principal is the users table's user: true"); }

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

    @Test @org.springframework.security.test.context.support.WithMockUser(username = "Nobody", authorities = "OWNER")
    void m1MockUserNobody() throws Exception { String w = who(); int s = customers(); System.out.println("U18 TABLEPROOF @WithMockUser(Nobody, OWNER): GET /customers " + s + " · " + w); assertThat(w).endsWith("the principal is the users table's user: false"); }

    @Test @org.springframework.security.test.context.support.WithMockUser(username = "Asha", authorities = "OWNER")
    void m2MockUserAsha() throws Exception { String w = who(); int s = customers(); System.out.println("U18 TABLEPROOF @WithMockUser(Asha, OWNER): GET /customers " + s + " · " + w); assertThat(w).endsWith("the principal is the users table's user: false"); }

    /** Not asked by the GET-path sweep: pages Spring Security's own filters serve (no handler-method mapping holds them). */
    @Test
    void l1FilterServedPages() throws Exception {
        SortedSet<String> derived = paths();
        Map<String, Integer> st = new TreeMap<>();
        for (String p : new String[] {"/login", "/login/ott", "/logout"}) st.put(p, mvc().perform(get(p).accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus());
        long held = st.keySet().stream().filter(derived::contains).count();
        System.out.println("U18 LIMIT pages Spring Security's filters serve, asked as the GET-path sweep asks: " + st + " · held by a handler-method mapping: " + held);
        assertThat(held).isZero();
    }

    @Test
    void s1ScanCheck() {
        long n = Arrays.stream(ctx.getBeanDefinitionNames()).map(ctx::getType)
                .filter(t -> t != null && t.getName().matches(".*(Ev18|GetPathSweep|WithTiffinBoxUser|TiffinBoxUserFactory|Scanned).*")).count();
        System.out.println("U18 SCAN beans of a unit-18 test class in TiffinBoxApp's context " + n);
        assertThat(n).isZero();
    }
}
