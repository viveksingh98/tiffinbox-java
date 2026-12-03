package com.tiffinbox.web;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;

/** Course 10, unit 18 - the exercise, on the labelled copy: the copy's settings. The solution: the default policy, IF_REQUIRED - a session when one is needed (the sign-in), CSRF untouched. */
@Configuration(proxyBeanMethods = false)
class Exercise18 {

    @Bean
    Copy18.Http18 exercise18Settings() {
        return http -> {
            http.sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.IF_REQUIRED));
        };
    }
}
