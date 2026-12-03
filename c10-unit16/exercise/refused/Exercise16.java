package com.tiffinbox.web;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/** Course 10, unit 16 - a WRONG solution, refused by name: one session per user, with .none() kept. It limits sessions; it does not move the sign-in off his id. */
@Configuration(proxyBeanMethods = false)
class Exercise16 {

    @Bean
    Copy16.Sessions16 exercise16Sessions() {
        return s -> {
            s.sessionFixation(f -> f.none());
            s.maximumSessions(1);
        };
    }
}
