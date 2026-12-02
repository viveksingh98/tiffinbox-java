package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import java.nio.charset.StandardCharsets;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/**
 * Course 9, unit 25: the two routes no earlier test named - a pause read under the customer and the kitchen's counts - each pinned by
 * one MockMvc request over the whole application context (H2 in memory, no socket). What this does NOT catch: the routes' real framing
 * on a port (the unit's receipts read that), and any store other than H2.
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class RouteCoverageTest {

    static final String PAUSE_NOBODY_HAS = "/api/v1/customers/Nobody/pauses/1";
    static final String KITCHEN = "/kitchen";

    @Autowired
    WebApplicationContext ctx;

    private MockHttpServletResponse ask(String path) throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).build();
        return mvc.perform(get(path)).andReturn().getResponse();
    }

    @Test
    void aPauseNobodyHasIsTheRoutesOwnNotFound() throws Exception {
        MockHttpServletResponse a = ask(PAUSE_NOBODY_HAS);
        assertThat(a.getStatus()).isEqualTo(404);
        assertThat(a.getContentAsString(StandardCharsets.UTF_8)).contains("no pause 1 for a customer named Nobody");
    }

    @Test
    void theKitchenAnswersItsTwoCounts() throws Exception {
        MockHttpServletResponse a = ask(KITCHEN);
        assertThat(a.getStatus()).isEqualTo(200);
        assertThat(a.getContentAsString(StandardCharsets.UTF_8)).contains("\"ordersCooked\"").contains("\"ordersValue\"");
    }
}
