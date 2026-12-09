package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContext;
import org.springframework.security.test.context.TestSecurityContextHolder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import org.springframework.web.context.WebApplicationContext;

/** HARNESS (ev41, 2026-12-09) - a test TiffinBox does not ship: MockMvc built WITHOUT the security chain. Copied from the S7 probe's
 *  ProbeS7SecurityTest (its H1 / H2 rows: one line "U41ROW <row> <status>"), plus:
 *  h1Asserting - BLOCK (5): asserts 200 AND a body key the handler writes ($[0].name, TiffinBoxServer.customers()) on MockMvc built
 *  without the chain; with -Dunit41.chain=on (the ONE thing changed) the same test builds it WITH apply(springSecurity()).
 *  j0 - BLOCK (6): the Authentication jwt() places in the test security context, its authorities printed as text. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class Unit41HarnessTest {
    @Autowired WebApplicationContext ctx;

    private MockMvc withChain() { return MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build(); }
    private MockMvc noChain() { return MockMvcBuilders.webAppContextSetup(ctx).build(); }
    private static MockHttpServletRequestBuilder customers() { return get("/customers").accept(MediaType.APPLICATION_JSON); }

    private void row(String name, MockMvc mvc, MockHttpServletRequestBuilder rq) throws Exception {
        MockHttpServletResponse r = mvc.perform(rq).andReturn().getResponse();
        String ch = r.getHeader("WWW-Authenticate");
        System.out.println("U41ROW " + name + " " + r.getStatus() + (ch == null ? "" : " WWW-Authenticate=" + ch.split(" ")[0]));
    }

    // the hook pair, as the probe printed it: the same anonymous request, the chain applied or not - one thing changed
    @Test void h1_anonymousNoChain() throws Exception { row("H1-anonymous-no-chain", noChain(), customers()); }
    @Test void h2_anonymousWithChain() throws Exception { row("H2-anonymous-with-chain", withChain(), customers()); }

    // BLOCK (5): an ASSERTING test - 200 and the first customer's name key, nobody signed in
    @Test void h1Asserting() throws Exception {
        boolean chain = "on".equals(System.getProperty("unit41.chain"));
        System.out.println("U41ROW H1A-asserting chain=" + (chain ? "on (apply(springSecurity()))" : "off (no springSecurity())"));
        (chain ? withChain() : noChain()).perform(customers()).andExpect(status().isOk()).andExpect(jsonPath("$[0].name").exists());
    }

    // BLOCK (6): jwt()'s defaults - the Authentication it saves, read back from the test security context
    // (ev41, 20:07: the first version read TestSecurityContextHolder and found no Authentication there - NPE, filed void; the
    //  post-processor saves its SecurityContext on the request, so the request's attributes are read instead, each named.)
    @Test void j0_jwtDefaultAuthentication() throws Exception {
        MockHttpServletRequest rq = jwt().postProcessRequest(new MockHttpServletRequest());
        int found = 0;
        for (String n : java.util.Collections.list(rq.getAttributeNames())) {
            if (rq.getAttribute(n) instanceof SecurityContext sc && sc.getAuthentication() != null) {
                Authentication a = sc.getAuthentication(); found++;
                System.out.println("U41ROW J0-jwt-default type=" + a.getClass().getSimpleName() + " name=" + a.getName() + " authorities=" + a.getAuthorities());
            }
        }
        Authentication t = TestSecurityContextHolder.getContext().getAuthentication();
        System.out.println("U41ROW J0-sources request-attributes-with-a-context=" + found + " TestSecurityContextHolder=" + (t == null ? "empty" : t.getClass().getSimpleName()));
        assertThat(found).as("a SecurityContext with an Authentication on the request").isGreaterThan(0);
    }
}
