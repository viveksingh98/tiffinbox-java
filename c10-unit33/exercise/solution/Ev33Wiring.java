package com.tiffinbox.web;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Lazy;
import org.springframework.security.access.PermissionEvaluator;
import org.springframework.security.access.expression.method.DefaultMethodSecurityExpressionHandler;
import org.springframework.security.access.expression.method.MethodSecurityExpressionHandler;

/**
 * Course 10, unit 33 exercise (a solution). On this pin a PermissionEvaluator bean on its own is not used by method security:
 * hasPermission is answered by DenyAllPermissionEvaluator. The evaluator counts once it is set on a declared expression handler.
 * (If the app also has a RoleHierarchy bean, set it on this handler too - unit 34.)
 */
@Configuration(proxyBeanMethods = false)
class Ev33Wiring {

    @Bean
    static MethodSecurityExpressionHandler ev33ExpressionHandler(@Lazy PermissionEvaluator evaluator) {
        DefaultMethodSecurityExpressionHandler handler = new DefaultMethodSecurityExpressionHandler();
        handler.setPermissionEvaluator(evaluator);
        return handler;
    }
}
