package com.tiffinbox.web;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

/**
 * LABELLED HARNESS COPY - Course 10 unit 38 "CORS and Security Together" (harness, never TiffinBox's). The S6 probe's ProbeS6 (2026-12-08)
 * cut down to its CORS switches plus the exercise's wrong answer; every switch is a start property, so each labelled copy changes one thing:
 *   probe.s6.mvccors = ORIGIN   a WebMvcConfigurer: /api/** for ORIGIN, GET POST PATCH, headers Content-Type X-CSRF-TOKEN Idempotency-Key  - C1
 *   probe.s6.cors = chain       + http.cors(Customizer.withDefaults()) (no CorsConfigurationSource bean: Spring MVC's mapping is read)    - C2
 *   probe.s6.cred = true        + allowCredentials(true) on the mapping (with ORIGIN = *)                                                - C3
 *   probe.s6.optpermit = true   + requestMatchers(HttpMethod.OPTIONS, "/**").permitAll() ahead of the anchor's rules - the exercise's
 *                               wrong answer W (with the C1 mapping, WITHOUT http.cors)
 * With no property set apply() returns at once and no bean below is created: the chain is c10-tiffinbox's byte for byte (29 filters).
 * harness/mktp38.py copies this file into a copy of after/ (= c10-tiffinbox) and adds ONE line to TiffinBoxSecurity BEFORE its
 * authorizeHttpRequests(...) call (the wrong answer's OPTIONS rule must come before the anchor's anyRequest()):
 *   ProbeS6.apply(http, env);
 */
@Configuration(proxyBeanMethods = false)
class ProbeS6 {

    static void apply(HttpSecurity http, Environment env) throws Exception {
        if ("true".equals(env.getProperty("probe.s6.optpermit"))) {
            http.authorizeHttpRequests(a -> a.requestMatchers(HttpMethod.OPTIONS, "/**").permitAll());
        }
        if ("chain".equals(env.getProperty("probe.s6.cors"))) {
            http.cors(Customizer.withDefaults());
        }
    }

    @Bean
    @org.springframework.boot.autoconfigure.condition.ConditionalOnProperty("probe.s6.mvccors")
    WebMvcConfigurer probeS6MvcCors(Environment env) {
        String origin = env.getProperty("probe.s6.mvccors");
        boolean cred = Boolean.parseBoolean(env.getProperty("probe.s6.cred", "false"));
        return new WebMvcConfigurer() {
            @Override
            public void addCorsMappings(CorsRegistry r) {
                r.addMapping("/api/**").allowedOrigins(origin).allowedMethods("GET", "POST", "PATCH")
                        .allowedHeaders("Content-Type", "X-CSRF-TOKEN", "Idempotency-Key").allowCredentials(cred);
            }
        };
    }
}
