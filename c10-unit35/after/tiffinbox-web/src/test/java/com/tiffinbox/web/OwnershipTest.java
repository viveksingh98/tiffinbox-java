package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.httpBasic;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.asyncDispatch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Course 10, unit 32: whose bill. Through TiffinBox's own filter chain (MockMvc with Spring Security applied, the users table's real
 * sign-in over HTTP Basic): the bill and the link to it answer the customer named in the path, or the owner; Ravi (CUSTOMER) is refused
 * Meera's. The signed download is not ruled per name - a link minted by the ruled mint is its own proof - so a link Asha minted for
 * Meera opens for Ravi too. No test counts rows (other tests in the same context add customers).
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class OwnershipTest {

    private static final String FIRST_LINE = "day,customer,meals,price per meal,amount";
    private static final Pattern HREF = Pattern.compile("\"href\":\"([^\"]+)\"");

    @Autowired
    WebApplicationContext ctx;

    private MockHttpServletResponse ask(String path, String who, String password) throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        MvcResult r = mvc.perform(get(path).with(httpBasic(who, password))).andReturn();
        if (r.getRequest().isAsyncStarted()) {
            r.getAsyncResult();
            r = mvc.perform(asyncDispatch(r)).andReturn();
        }
        return r.getResponse();
    }

    private String link(String name, String who, String password) throws Exception {
        Matcher m = HREF.matcher(ask("/api/v1/customers/" + name + "/bill-link", who, password).getContentAsString());
        assertThat(m.find()).as(who + " mints a link to " + name + "'s bill").isTrue();
        return m.group(1);
    }

    @Test
    void raviIsRefusedMeerasBill() throws Exception {
        assertThat(ask("/api/v1/customers/Meera/bill", "Ravi", TestUsers.RAVI).getStatus()).as("Ravi GET Meera's bill").isEqualTo(403);
    }

    @Test
    void raviGetsHisOwnBill() throws Exception {
        MockHttpServletResponse a = ask("/api/v1/customers/Ravi/bill", "Ravi", TestUsers.RAVI);
        assertThat(a.getStatus()).as("Ravi GET his own bill").isEqualTo(200);
        assertThat(a.getContentAsString()).as("Ravi's bill, first line").startsWith(FIRST_LINE);
    }

    @Test
    void ashaGetsMeerasBill() throws Exception {
        MockHttpServletResponse a = ask("/api/v1/customers/Meera/bill", "Asha", TestUsers.ASHA);
        assertThat(a.getStatus()).as("Asha (OWNER) GET Meera's bill").isEqualTo(200);
        assertThat(a.getContentAsString()).as("Meera's bill, first line").startsWith(FIRST_LINE);
    }

    @Test
    void raviIsRefusedMeerasBillLink() throws Exception {
        assertThat(ask("/api/v1/customers/Meera/bill-link", "Ravi", TestUsers.RAVI).getStatus()).as("Ravi GET Meera's bill-link").isEqualTo(403);
    }

    @Test
    void raviMintsHisOwnBillLink() throws Exception {
        String href = link("Ravi", "Ravi", TestUsers.RAVI);
        assertThat(ask(href, "Ravi", TestUsers.RAVI).getStatus()).as("Ravi opens his own signed link").isEqualTo(200);
    }

    /** No credentials, and the path names the anonymous user's own name: the rule still asks for a sign-in (Basic's 401). */
    @Test
    void anonymousIsAskedToSignIn() throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        assertThat(mvc.perform(get("/api/v1/customers/anonymousUser/bill").accept("application/json")).andReturn().getResponse().getStatus())
                .as("no one signed in GET /api/v1/customers/anonymousUser/bill").isEqualTo(401);
    }

    @Test
    void aSignedLinkIsItsOwnProof() throws Exception {
        String href = link("Meera", "Asha", TestUsers.ASHA);
        assertThat(ask(href, "Ravi", TestUsers.RAVI).getStatus()).as("Ravi opens the link Asha minted for Meera").isEqualTo(200);
    }
}
