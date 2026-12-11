package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.jwt;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.oidcLogin;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.user;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/**
 * Course 10, unit 41: the security test toolkit on TiffinBox's own filter chain - MockMvc with Spring Security applied
 * ({@code apply(springSecurity())}), the default run (no profile). GET /customers is ruled {@code hasAuthority("OWNER")}; POST /logout
 * needs the CSRF token. Each test asserts one answer; its partner changes ONE thing (the token, or the OWNER authority) and asserts the
 * other answer. Request post-processors used: {@code user()}, {@code csrf()}, {@code jwt()}, {@code oidcLogin()}; and {@code @WithMockUser}.
 * {@code jwt()} and {@code oidcLogin()} place an authentication in the test's security context: the default run has no JwtDecoder bean
 * (NoResourceServerByDefaultTest) and no client registration, and neither is asked here.
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class SecurityTestToolkitTest {

    @Autowired
    WebApplicationContext ctx;

    private MockMvc mvc() {
        return MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
    }

    private static MockHttpServletRequestBuilder customers() {
        return get("/customers").accept(MediaType.APPLICATION_JSON);
    }

    private static MockHttpServletRequestBuilder logout() {
        return post("/logout").accept(MediaType.TEXT_HTML);
    }

    private static SimpleGrantedAuthority owner() {
        return new SimpleGrantedAuthority("OWNER");
    }

    private static MockHttpServletResponse answer(MockMvc mvc, MockHttpServletRequestBuilder request) throws Exception {
        return mvc.perform(request).andReturn().getResponse();
    }

    // the chain applied: nobody signed in -> 401 with HTTP Basic's challenge
    @Test
    void anonymousIsChallengedThroughTheChain() throws Exception {
        MockMvc chained = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        MockHttpServletResponse r = answer(chained, customers());
        assertThat(r.getStatus()).as("H2 anonymous GET /customers with the chain").isEqualTo(401);
        assertThat(r.getHeader("WWW-Authenticate")).as("H2 WWW-Authenticate").startsWith("Basic");
    }

    // csrf(): the same signed-in POST /logout, without and with the token
    @Test
    void signedInLogoutWithoutTheTokenIsRefused() throws Exception {
        MockHttpServletResponse r = answer(mvc(), logout().with(user("asha")));
        assertThat(r.getStatus()).as("C1 POST /logout as user(asha), no csrf()").isEqualTo(403);
    }

    @Test
    void signedInLogoutWithTheTokenSignsOut() throws Exception {
        MockHttpServletResponse r = answer(mvc(), logout().with(user("asha")).with(csrf()));
        assertThat(r.getStatus()).as("C2 POST /logout as user(asha) with csrf()").isEqualTo(302);
        assertThat(r.getHeader("Location")).as("C2 Location").isEqualTo("/login?logout");
    }

    // user(): its defaults, then the OWNER authority
    @Test
    void userWithItsDefaultsIsRefusedTheList() throws Exception {
        MockHttpServletResponse r = answer(mvc(), customers().with(user("asha")));
        assertThat(r.getStatus()).as("U1 GET /customers as user(asha)").isEqualTo(403);
    }

    @Test
    void userWithOwnerReadsTheList() throws Exception {
        MockHttpServletResponse r = answer(mvc(), customers().with(user("asha").authorities(owner())));
        assertThat(r.getStatus()).as("U2 GET /customers as user(asha) with OWNER").isEqualTo(200);
    }

    // jwt(): its defaults, then the OWNER authority
    @Test
    void jwtWithItsDefaultsIsRefusedTheList() throws Exception {
        MockHttpServletResponse r = answer(mvc(), customers().with(jwt()));
        assertThat(r.getStatus()).as("J1 GET /customers with jwt()").isEqualTo(403);
    }

    @Test
    void jwtWithOwnerReadsTheList() throws Exception {
        MockHttpServletResponse r = answer(mvc(), customers().with(jwt().authorities(owner())));
        assertThat(r.getStatus()).as("J2 GET /customers with jwt() and OWNER").isEqualTo(200);
    }

    // oidcLogin(): its defaults, then the OWNER authority
    @Test
    void oidcLoginWithItsDefaultsIsRefusedTheList() throws Exception {
        MockHttpServletResponse r = answer(mvc(), customers().with(oidcLogin()));
        assertThat(r.getStatus()).as("O1 GET /customers with oidcLogin()").isEqualTo(403);
    }

    @Test
    void oidcLoginWithOwnerReadsTheList() throws Exception {
        MockHttpServletResponse r = answer(mvc(), customers().with(oidcLogin().authorities(owner())));
        assertThat(r.getStatus()).as("O2 GET /customers with oidcLogin() and OWNER").isEqualTo(200);
    }

    // @WithMockUser: its defaults, then authorities = OWNER
    @Test @WithMockUser
    void mockUserWithItsDefaultsIsRefusedTheList() throws Exception {
        MockHttpServletResponse r = answer(mvc(), customers());
        assertThat(r.getStatus()).as("W1 GET /customers under @WithMockUser").isEqualTo(403);
    }

    @Test @WithMockUser(authorities = "OWNER")
    void mockUserWithOwnerReadsTheList() throws Exception {
        MockHttpServletResponse r = answer(mvc(), customers());
        assertThat(r.getStatus()).as("W2 GET /customers under @WithMockUser(authorities = OWNER)").isEqualTo(200);
    }

    // Course 10, unit 43: the API list is the owner's - a signed-in non-owner is refused
    @Test
    void signedInNonOwnerIsRefusedTheApiListAndTheOwnerReadsIt() throws Exception {
        MockHttpServletResponse r = answer(mvc(), get("/api/v1/customers").accept(MediaType.APPLICATION_JSON).with(user("ravi")));
        assertThat(r.getStatus()).as("L1 GET /api/v1/customers as user(ravi)").isEqualTo(403);
        MockHttpServletResponse o = answer(mvc(), get("/api/v1/customers").accept(MediaType.APPLICATION_JSON).with(user("asha").authorities(owner())));
        assertThat(o.getStatus()).as("L2 GET /api/v1/customers as user(asha) with OWNER").isEqualTo(200);
    }
}
