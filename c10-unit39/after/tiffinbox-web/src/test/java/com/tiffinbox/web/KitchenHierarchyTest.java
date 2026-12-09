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
 * Course 10, unit 34: the kitchen's own login and the hierarchy above it, through TiffinBox's own filter chain (MockMvc with Spring Security
 * applied, the users table's real sign-in over HTTP Basic). {@code /kitchen} asks for KITCHEN; Kiran (V9) holds it; Asha holds OWNER and
 * reaches the kitchen only through the RoleHierarchy bean {@code OWNER > KITCHEN} - without the bean, or with the bean written in the
 * prefixed builder form, ashaReadsTheKitchen turns red. Kiran is refused the owner's routes; Ravi (CUSTOMER) is refused the kitchen.
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class KitchenHierarchyTest {

    @Autowired
    WebApplicationContext ctx;

    private int status(String path, String who, String password) throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        return mvc.perform(get(path).accept(MediaType.APPLICATION_JSON).with(httpBasic(who, password))).andReturn().getResponse().getStatus();
    }

    @Test
    void ashaReadsTheKitchen() throws Exception {
        assertThat(status("/kitchen", "Asha", TestUsers.ASHA)).as("Asha (OWNER) GET /kitchen").isEqualTo(200);
    }

    @Test
    void kiranReadsTheKitchen() throws Exception {
        assertThat(status("/kitchen", "Kiran", TestUsers.KIRAN)).as("Kiran (KITCHEN) GET /kitchen").isEqualTo(200);
    }

    @Test
    void kiranIsRefusedTheRevenue() throws Exception {
        assertThat(status("/revenue", "Kiran", TestUsers.KIRAN)).as("Kiran (KITCHEN) GET /revenue").isEqualTo(403);
    }

    @Test
    void kiranIsRefusedTheDashboard() throws Exception {
        assertThat(status("/dashboard", "Kiran", TestUsers.KIRAN)).as("Kiran (KITCHEN) GET /dashboard").isEqualTo(403);
    }

    @Test
    void raviIsRefusedTheKitchen() throws Exception {
        assertThat(status("/kitchen", "Ravi", TestUsers.RAVI)).as("Ravi (CUSTOMER) GET /kitchen").isEqualTo(403);
    }
}
