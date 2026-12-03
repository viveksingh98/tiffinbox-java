package com.tiffinbox.web;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;

/** Course 10, unit 18 - the exercise, on the labelled copy: the copy's settings. A PLANT of the check: the refused answer in its other spelling (a method reference). */
@Configuration(proxyBeanMethods = false)
class Exercise18 {

    @Bean
    Copy18.Http18 exercise18Settings() {
        return http -> {
            http.sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.IF_REQUIRED));
            http.csrf(AbstractHttpConfigurer::disable);
        };
    }
}
