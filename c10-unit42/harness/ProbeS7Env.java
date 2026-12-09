package com.tiffinbox.web;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/** PROBE S7 (2026-12-09) - a LABELLED harness, never TiffinBox's. Two start-property switches, each off by default (with neither, no
 *  bean of this file exists and the chain is the anchor's):
 *  probe.s7.env=authenticated - a chain BEFORE TiffinBox's, for /actuator/env/** only, that asks for any signed-in user (the common
 *    mistake: "the actuator needs a login") instead of the anchor's owner-with-two-factors rule;
 *  probe.s7.boom=on - GET /probe42/boom throws an IllegalStateException whose message names a made-up internal detail, so Boot's
 *    error answer can be read with and without server.error.include-*. */
@Configuration
class ProbeS7Env {
    @Bean @Order(0) @ConditionalOnProperty(name = "probe.s7.env", havingValue = "authenticated")
    SecurityFilterChain probeS7EnvChain(HttpSecurity http) throws Exception {
        http.securityMatcher("/actuator/env/**")
            .authorizeHttpRequests(a -> a.anyRequest().authenticated())
            .httpBasic(Customizer.withDefaults());
        return http.build();
    }

    @RestController @ConditionalOnProperty(name = "probe.s7.boom", havingValue = "on")
    static class Boom {
        @GetMapping("/probe42/boom")
        String boom() { throw new IllegalStateException("probe42: internal detail com.tiffinbox.secret.Ledger#row=7"); }
    }
}
