package com.tiffinbox.web;

import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Course 10, unit 33 exercise (THE WRONG SOLUTION, kept to be refused by name): "make him admin" - Ravi re-stored with the OWNER
 * authority. The list is not asked any better for it: hasPermission is still answered by DenyAllPermissionEvaluator.
 */
@Configuration(proxyBeanMethods = false)
class Ev33Wiring {

    @Bean
    ApplicationRunner ev33MakeRaviOwner(JdbcTemplate jdbc) {
        return args -> jdbc.update("update app_user set authority = 'OWNER' where username = 'Ravi'");
    }
}
