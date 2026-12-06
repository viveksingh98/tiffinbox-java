package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.httpBasic;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/**
 * Course 10, unit 29: one test per owner route, through TiffinBox's own filter chain (MockMvc with Spring Security applied, the users
 * table's real sign-in over HTTP Basic). The rules are read top to bottom and the first match wins: a broader line written ABOVE the
 * owner line ({@code requestMatchers("/**").authenticated()}) would answer Ravi first and let him in - these tests turn red on that line.
 * Ravi (CUSTOMER) is refused each owner route; Asha (OWNER) reads each one.
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class OwnerRoutesTest {

    @Autowired
    WebApplicationContext ctx;

    private int status(String path, String who, String password) throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        return mvc.perform(get(path).accept(MediaType.APPLICATION_JSON).with(httpBasic(who, password))).andReturn().getResponse().getStatus();
    }

    @Test
    void raviIsRefusedTheRevenue() throws Exception {
        assertThat(status("/revenue", "Ravi", TestUsers.RAVI)).as("Ravi GET /revenue").isEqualTo(403);
    }

    @Test
    void raviIsRefusedTheKitchen() throws Exception {
        assertThat(status("/kitchen", "Ravi", TestUsers.RAVI)).as("Ravi GET /kitchen").isEqualTo(403);
    }

    @Test
    void raviIsRefusedTheDashboard() throws Exception {
        assertThat(status("/dashboard", "Ravi", TestUsers.RAVI)).as("Ravi GET /dashboard").isEqualTo(403);
    }

    @Test
    void ashaReadsTheRevenue() throws Exception {
        assertThat(status("/revenue", "Asha", TestUsers.ASHA)).as("Asha GET /revenue").isEqualTo(200);
    }

    @Test
    void ashaReadsTheKitchen() throws Exception {
        assertThat(status("/kitchen", "Asha", TestUsers.ASHA)).as("Asha GET /kitchen").isEqualTo(200);
    }

    @Test
    void ashaReadsTheDashboard() throws Exception {
        assertThat(status("/dashboard", "Asha", TestUsers.ASHA)).as("Asha GET /dashboard").isEqualTo(200);
    }
}
