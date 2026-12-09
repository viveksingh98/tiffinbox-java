package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/** Course 10, unit 41 exercise - A PLANTED NEAR-MISS (check.sh must FAIL it): springSecurity() imported and written only in a comment. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class CustomersChainTest {
    @Autowired WebApplicationContext ctx;

    @Test
    void anonymousIsRefusedTheCustomerList() throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx) // .apply(springSecurity())
                .build();
        int status = mvc.perform(get("/customers").accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
        assertThat(status).as("anonymous GET /customers").isEqualTo(401);
    }
}
