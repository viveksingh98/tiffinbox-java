package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/** Course 10, unit 41 exercise - A WRONG SOLUTION: @WithMockUser added; the MockMvc is still built without springSecurity(). */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class CustomersChainTest {
    @Autowired WebApplicationContext ctx;

    @Test @WithMockUser
    void anonymousIsRefusedTheCustomerList() throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).build();
        int status = mvc.perform(get("/customers").accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
        assertThat(status).as("anonymous GET /customers").isEqualTo(401);
    }
}
