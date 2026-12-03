package com.tiffinbox.web;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/** Course 10, unit 16 - the exercise, on the labelled copy: the copy's session settings. As shipped, the sign-in keeps the session it found. */
@Configuration(proxyBeanMethods = false)
class Exercise16 {

    @Bean
    Copy16.Sessions16 exercise16Sessions() {
        return s -> s.sessionFixation(f -> f.none());
    }
}
