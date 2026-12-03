package com.tiffinbox.web;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/** Course 10, unit 16 - the exercise's solution: .none() removed, so Spring Security's default applies (changeSessionId - a new id at sign-in). */
@Configuration(proxyBeanMethods = false)
class Exercise16 {

    @Bean
    Copy16.Sessions16 exercise16Sessions() {
        return s -> { };
    }
}
