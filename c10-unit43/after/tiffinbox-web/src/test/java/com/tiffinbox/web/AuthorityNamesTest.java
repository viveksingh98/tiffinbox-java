package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.httpBasic;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import java.util.List;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/**
 * Course 10, unit 30: an authority is a plain string, stored as written. TiffinBox's users table gives Asha {@code OWNER} and Ravi
 * {@code CUSTOMER} - no {@code ROLE_} prefix. The owner line asks for that exact string ({@code hasAuthority("OWNER")}): Asha passes it,
 * Ravi is refused. A role check ({@code hasRole("OWNER")}) asks for {@code ROLE_OWNER}, which no one here holds - with it on the owner
 * line Asha's assertion below turns red.
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class AuthorityNamesTest {

    @Autowired
    WebApplicationContext ctx;

    @Autowired
    UserDetailsService users;

    private List<String> stored(String who) {
        return users.loadUserByUsername(who).getAuthorities().stream().map(GrantedAuthority::getAuthority).sorted().toList();
    }

    private int status(String path, String who, String password) throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        return mvc.perform(get(path).accept(MediaType.APPLICATION_JSON).with(httpBasic(who, password))).andReturn().getResponse().getStatus();
    }

    @Test
    void ashasStoredAuthorityIsOwner() {
        assertThat(stored("Asha")).as("Asha's stored authorities").containsExactly("OWNER");
    }

    @Test
    void ravisStoredAuthorityIsCustomer() {
        assertThat(stored("Ravi")).as("Ravi's stored authorities").containsExactly("CUSTOMER");
    }

    @Test
    void noStoredAuthorityStartsWithRole() {
        assertThat(List.of(stored("Asha"), stored("Ravi")).stream().flatMap(List::stream).filter(a -> a.startsWith("ROLE_")).toList())
                .as("stored authorities starting with ROLE_").isEmpty();
    }

    @Test
    void ashaPassesTheOwnerLine() throws Exception {
        assertThat(status("/revenue", "Asha", TestUsers.ASHA)).as("Asha GET /revenue through the owner line").isEqualTo(200);
    }

    @Test
    void raviIsRefusedByTheOwnerLine() throws Exception {
        assertThat(status("/revenue", "Ravi", TestUsers.RAVI)).as("Ravi GET /revenue through the owner line").isEqualTo(403);
    }
}
