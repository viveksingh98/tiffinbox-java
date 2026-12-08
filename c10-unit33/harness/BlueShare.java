package com.tiffinbox.web;

import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.authentication.AuthenticationTrustResolverImpl;
import org.springframework.security.authorization.AuthorizationDecision;
import org.springframework.security.authorization.AuthorizationManager;
import org.springframework.security.web.access.intercept.RequestAuthorizationContext;

/**
 * BLUE S5B HARNESS (RED-C10-S5B #791) — the plain alternative to an ACL: a shares table read by unit 32's own request rule. Only with
 * --blue.share=OWNER:GRANTEE (one row) or --blue.share=none (the table, no row): a one-table schema (created at start, H2) and the bill
 * line's rule = unit 32's billOwner() OR a row (customer_name = the path's {name}, grantee = the signed-in name). No ACL module class.
 */
@Configuration(proxyBeanMethods = false)
class BlueShare {

    static AuthorizationManager<RequestAuthorizationContext> billOwnerOrShared(JdbcTemplate jdbc) {
        var base = TiffinBoxSecurity.billOwner();
        var signedIn = new AuthenticationTrustResolverImpl();
        return (who, context) -> {
            var first = base.authorize(who, context);
            if (first != null && first.isGranted()) {
                return first;
            }
            var user = who.get();
            if (!signedIn.isAuthenticated(user)) {
                return first;
            }
            Integer n = jdbc.queryForObject("select count(*) from customer_share where customer_name = ? and grantee = ?", Integer.class,
                    context.getVariables().get("name"), user.getName());
            return new AuthorizationDecision(n != null && n > 0);
        };
    }

    @Bean
    ApplicationRunner blueShareSeed(JdbcTemplate jdbc, Environment env) {
        return args -> {
            String share = env.getProperty("blue.share", "");
            if (share.isEmpty()) {
                return;
            }
            jdbc.execute("create table customer_share (customer_name varchar(60) not null, grantee varchar(60) not null)");
            if (share.contains(":")) {
                String[] p = share.split(":");
                jdbc.update("insert into customer_share (customer_name, grantee) values (?, ?)", p[0], p[1]);
            }
            System.out.println("BLUE-S5B share table: " + jdbc.queryForObject("select count(*) from customer_share", Integer.class) + " row(s)");
        };
    }
}
