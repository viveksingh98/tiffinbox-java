package com.tiffinbox.web;

import java.util.Optional;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.domain.AuditorAware;
import org.springframework.security.authentication.AnonymousAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;

/**
 * Course 10, unit 06: who is saving - the auditor Spring Data's auditing asks before each INSERT and UPDATE of a customer
 * (CustomerEntity's {@code @CreatedBy} and {@code @LastModifiedBy}). It reads the principal from the SecurityContextHolder: the security
 * context of the thread that saves, which Spring Security filled for this request on Tomcat's request thread. No principal, or the
 * anonymous one, answers empty and the columns stay NULL.
 *
 * <p>The context is a thread's: a save handed to another thread (an {@code @Async} method, a pool) sees no principal unless the
 * hand-off carries it - ../c10-unit06 measures each hand-off; none is part of TiffinBox. The holder's strategy stays Spring Security's
 * default (a {@code ThreadLocal}); this class sets none.
 */
@Configuration(proxyBeanMethods = false)
class TiffinBoxAuditor {

    @Bean
    AuditorAware<String> principalAuditor() {
        return () -> {
            Authentication a = SecurityContextHolder.getContext().getAuthentication();
            if (a == null || !a.isAuthenticated() || a instanceof AnonymousAuthenticationToken) {
                return Optional.empty();
            }
            return Optional.of(a.getName());
        };
    }
}
