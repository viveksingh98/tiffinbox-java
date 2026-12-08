package com.tiffinbox.web;

import org.springframework.beans.factory.ObjectProvider;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.security.access.expression.method.DefaultMethodSecurityExpressionHandler;
import org.springframework.security.access.expression.method.MethodSecurityExpressionHandler;
import org.springframework.security.access.hierarchicalroles.RoleHierarchy;
import org.springframework.security.access.hierarchicalroles.RoleHierarchyImpl;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * C10 UNIT 34 HARNESS (ev34 2026-12-08) - never shipped; copied into a copy of after/ by harness/mk34.py. The S5B probe's unit-34 part of
 * ProbeS5B.java, re-made for the anchor that now SHIPS the kitchen split, the kitchen user Kiran (V9) and the bean OWNER > KITCHEN.
 * Every switch is a start property; with none set the tree answers as after/ (the shipped bean stands; the harness rule lines sit on paths
 * that exist nowhere else).
 *   ev34.h       = shipped (default: after/'s own bean) | none (no bean) | bare (OWNER > CUSTOMER, no prefix) | prefix (the docs' builder:
 *                  withDefaultRolePrefix().role("OWNER").implies("CUSTOMER")) | kprefix (the same builder for KITCHEN - the exercise's wrong
 *                  solution)
 *   ev34.handler = off (default) | on (a declared DefaultMethodSecurityExpressionHandler, no hierarchy set on it) | withbean (the same handler
 *                  given the RoleHierarchy bean). No permission evaluator: unit 33 declared such a handler to carry the ACL evaluator.
 *   ev34.k       = (unset) | on - a rule line ABOVE the shipped kitchen line: /kitchen hasAnyAuthority("OWNER", "KITCHEN") (the card's near miss)
 * Labelled routes: /probe/s5b/h/req (request rule hasAuthority CUSTOMER) · /probe/s5b/h/manual (a hand-built
 * AuthorityAuthorizationManager.hasAuthority CUSTOMER) · /probe/s5b/h/m (@PreAuthorize hasAuthority CUSTOMER on a non-final service) ·
 * /probe/s5b/whoami (the signed-in name and the stored authorities).
 */
@Configuration(proxyBeanMethods = false)
class Ev34Probe {

    static String[] kPaths(Environment env) {
        return env.getProperty("ev34.k", "").isEmpty() ? new String[]{"/probe/ev34/never/k"} : new String[]{"/kitchen"};
    }

    @Bean
    @ConditionalOnExpression("'${ev34.h:shipped}' == 'bare' or '${ev34.h:shipped}' == 'prefix' or '${ev34.h:shipped}' == 'kprefix'")
    static RoleHierarchy ev34RoleHierarchy(Environment env) {
        String h = env.getProperty("ev34.h");
        return switch (h) {
            case "bare" -> RoleHierarchyImpl.fromHierarchy("OWNER > CUSTOMER");
            case "prefix" -> RoleHierarchyImpl.withDefaultRolePrefix().role("OWNER").implies("CUSTOMER").build();
            case "kprefix" -> RoleHierarchyImpl.withDefaultRolePrefix().role("OWNER").implies("KITCHEN").build();
            default -> throw new IllegalStateException("ev34.h=" + h);
        };
    }

    @Bean
    @ConditionalOnExpression("'${ev34.handler:off}' == 'on' or '${ev34.handler:off}' == 'withbean'")
    static MethodSecurityExpressionHandler ev34ExpressionHandler(Environment env, ObjectProvider<RoleHierarchy> hierarchy) {
        DefaultMethodSecurityExpressionHandler h = new DefaultMethodSecurityExpressionHandler();
        if ("withbean".equals(env.getProperty("ev34.handler"))) {   // the handler given the hierarchy bean (the one thing changed)
            hierarchy.ifAvailable(h::setRoleHierarchy);
        }
        return h;
    }

    /** A service that is not final: the method-security proxy is a subclass. */
    public static class Checks {
        @PreAuthorize("hasAuthority('CUSTOMER')")
        public String customerOnly() {
            return "method hasAuthority(CUSTOMER) passed";
        }
    }

    @Bean
    Checks ev34Checks() {
        return new Checks();
    }

    @RestController
    static class Routes {
        private final Checks checks;

        Routes(Checks checks) {
            this.checks = checks;
        }

        @GetMapping(value = "/probe/s5b/h/req", produces = "text/plain")
        String req() {
            return "request hasAuthority(CUSTOMER) passed";
        }

        @GetMapping(value = "/probe/s5b/h/manual", produces = "text/plain")
        String manual() {
            return "hand-built AuthorityAuthorizationManager passed";
        }

        @GetMapping(value = "/probe/s5b/h/m", produces = "text/plain")
        String method() {
            return checks.customerOnly();
        }

        @GetMapping(value = "/probe/s5b/whoami", produces = "text/plain")
        String whoami() {
            Authentication a = SecurityContextHolder.getContext().getAuthentication();
            return a.getName() + " " + a.getAuthorities().stream().map(GrantedAuthority::getAuthority).sorted().toList();
        }
    }
}
