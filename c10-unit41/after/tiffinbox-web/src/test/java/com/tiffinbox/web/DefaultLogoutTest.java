package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.csrf;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.user;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/** Course 10, unit 23: the default run (no registration) keeps Spring Security's own logout - a page request (Accept: text/html) gets
 *  302 to /login?logout, no provider named. (Without that header the default answers 204: HTTP Basic is on, so a non-page client gets a
 *  status, not a redirect.) */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class DefaultLogoutTest {
    @Autowired WebApplicationContext ctx;

    @Test
    void theDefaultLogoutStaysTiffinBoxsOwn() throws Exception {
        var mvc = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build();
        var r = mvc.perform(post("/logout").accept(MediaType.TEXT_HTML).with(csrf()).with(user("asha"))).andReturn().getResponse();
        assertThat(r.getStatus()).isEqualTo(302);
        assertThat(r.getHeader("Location")).isEqualTo("/login?logout");
    }
}
