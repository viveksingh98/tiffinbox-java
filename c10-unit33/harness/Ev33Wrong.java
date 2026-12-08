package com.tiffinbox.web;

import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * C10 UNIT 33 HARNESS (ev33 2026-12-08) - never shipped. The exercise's wrong solution ("make him admin") as a start switch: with
 * --ev33.owner=NAME the user NAME is re-stored with the OWNER authority before the first request (the Basic sign-in reads app_user on every
 * request). Nothing else changes.
 */
@Configuration(proxyBeanMethods = false)
class Ev33Wrong {

    @Bean
    @ConditionalOnProperty(name = "ev33.owner")
    ApplicationRunner ev33Owner(JdbcTemplate jdbc, Environment env) {
        return args -> System.out.println("EV33 wrong solution: app_user rows re-stored as OWNER: "
                + jdbc.update("update app_user set authority = 'OWNER' where username = ?", env.getProperty("ev33.owner")));
    }
}
