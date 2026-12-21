package com.tiffinbox.web;

import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.httpBasic;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import io.restassured.module.mockmvc.RestAssuredMockMvc;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/**
 * Course 11, unit 19: the base class of the tests the contract tool generates (baseClassForTests). The whole application (H2 in
 * memory), MockMvc with TiffinBox's own security chain applied, and every request signed in as Ravi over HTTP Basic - the customer
 * the contract's path names (TiffinBoxSecurity's billOwner rule), his password TestUsers' generated one.
 */
@TiffinBoxSpringTest
public abstract class ContractBase {

    @Autowired
    WebApplicationContext ctx;

    @BeforeEach
    void throughTheChainSignedInAsRavi() {
        RestAssuredMockMvc.mockMvc(MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity())
                .defaultRequest(get("/").with(httpBasic("Ravi", TestUsers.RAVI))).build());
    }
}
