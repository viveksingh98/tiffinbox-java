package com.tiffinbox.web;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;

/** Course 10, unit 18 - the exercise, on the labelled copy: the copy's settings. REFUSED BY NAME: the session given back AND CSRF switched off - the write route then takes a request with no token. */
@Configuration(proxyBeanMethods = false)
class Exercise18 {

    @Bean
    Copy18.Http18 exercise18Settings() {
        return http -> {
            http.sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.IF_REQUIRED));
            http.csrf(c -> c.disable());
        };
    }
}
