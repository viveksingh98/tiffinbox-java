package com.tiffinbox.web;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.cache.concurrent.ConcurrentMapCache;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Lazy;
import org.springframework.core.env.Environment;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.access.PermissionEvaluator;
import org.springframework.security.access.expression.method.DefaultMethodSecurityExpressionHandler;
import org.springframework.security.access.expression.method.MethodSecurityExpressionHandler;
import org.springframework.security.access.hierarchicalroles.RoleHierarchy;
import org.springframework.security.access.hierarchicalroles.RoleHierarchyImpl;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.acls.AclPermissionEvaluator;
import org.springframework.security.acls.domain.AclAuthorizationStrategy;
import org.springframework.security.acls.domain.AclAuthorizationStrategyImpl;
import org.springframework.security.acls.domain.BasePermission;
import org.springframework.security.acls.domain.ConsoleAuditLogger;
import org.springframework.security.acls.domain.DefaultPermissionGrantingStrategy;
import org.springframework.security.acls.domain.ObjectIdentityImpl;
import org.springframework.security.acls.domain.PrincipalSid;
import org.springframework.security.acls.domain.SpringCacheBasedAclCache;
import org.springframework.security.acls.jdbc.BasicLookupStrategy;
import org.springframework.security.acls.jdbc.JdbcMutableAclService;
import org.springframework.security.acls.jdbc.LookupStrategy;
import org.springframework.security.acls.model.AclCache;
import org.springframework.security.acls.model.MutableAcl;
import org.springframework.security.acls.model.PermissionGrantingStrategy;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import javax.sql.DataSource;
import java.util.List;

/**
 * S5B PROBE HARNESS 2026-12-08 - never shipped, never in D. Course 10, units 33-35 measured on a scratch copy of c10-tiffinbox (666f975).
 * Every switch is a start property; with none set the app behaves as the anchor (the chain gains matchers only for routes under
 * /probe/s5b/ and for paths that exist nowhere).
 *   probe.s5b.acl   = off (default) | on | handler | handlerh | nocache | defaultid | notx  - unit 33: spring-security-acl's beans (the module's own
 *                     classes: JdbcMutableAclService, BasicLookupStrategy, SpringCacheBasedAclCache, AclPermissionEvaluator); "on" exposes
 *                     the evaluator as a PermissionEvaluator bean only, "handler" also declares a MethodSecurityExpressionHandler carrying it;
 *                     nocache / defaultid / notx = one wiring step left out, to read the start's own words.
 *   probe.s5b.share = OWNER:GRANTEE  - one extra ACL entry: GRANTEE may READ OWNER's customer record (per-record sharing).
 *   probe.s5b.h     = none (default) | bare | roleprefix | kitchen | kitchen0  - unit 34: a RoleHierarchy bean (OWNER > CUSTOMER written with no
 *                     prefix; the same written with the default ROLE_ prefix; OWNER > KITCHEN with Sunil re-stored as KITCHEN;
 *                     kitchen0 = kitchen's rule and Sunil's row, NO hierarchy bean). handlerh = handler + the hierarchy bean set on it.
 *   probe.s5b.fix   = reads,writes  - unit 35's controls (rule lines in TiffinBoxSecurity, read through readPaths / writePaths / runPaths).
 */
@Configuration(proxyBeanMethods = false)
class ProbeS5B {

    static final String NEVER = "/probe/s5b/never";

    static boolean fix(Environment env, String which) {
        return List.of(env.getProperty("probe.s5b.fix", "").split(",")).contains(which);
    }

    static boolean kitchen(Environment env) {
        String h = env.getProperty("probe.s5b.h", "none");
        return h.equals("kitchen") || h.equals("kitchen0");
    }

    static String[] ownerPaths(Environment env) {
        return kitchen(env) ? new String[]{"/revenue", "/dashboard"} : new String[]{"/revenue", "/kitchen", "/dashboard"};
    }

    static String[] readPaths(Environment env) {
        return fix(env, "reads") ? new String[]{"/api/v1/customers/{name}"} : new String[]{NEVER + "/r"};
    }

    static String[] writePaths(Environment env) {
        return fix(env, "writes") ? new String[]{"/api/v1/customers/{name}"} : new String[]{NEVER + "/w"};
    }

    static String[] runPaths(Environment env) {
        return fix(env, "writes") ? new String[]{"/api/v1/billing-runs"} : new String[]{NEVER + "/b"};
    }

    // ---- unit 34: the hierarchy ----
    @Bean
    @ConditionalOnExpression("'${probe.s5b.h:none}' != 'none' and '${probe.s5b.h:none}' != 'kitchen0'")
    static RoleHierarchy probeRoleHierarchy(Environment env) {
        String h = env.getProperty("probe.s5b.h");
        return switch (h) {
            case "bare" -> RoleHierarchyImpl.fromHierarchy("OWNER > CUSTOMER");
            case "roleprefix" -> RoleHierarchyImpl.withDefaultRolePrefix().role("OWNER").implies("CUSTOMER").build();
            case "kitchen" -> RoleHierarchyImpl.fromHierarchy("OWNER > KITCHEN");
            default -> throw new IllegalStateException("probe.s5b.h=" + h);
        };
    }

    @Bean
    @ConditionalOnExpression("'${probe.s5b.h:none}' == 'kitchen' or '${probe.s5b.h:none}' == 'kitchen0'")
    ApplicationRunner probeKitchenUser(JdbcTemplate jdbc) {
        return args -> System.out.println("PROBE-S5B kitchen: app_user rows re-stored as KITCHEN: "
                + jdbc.update("update app_user set authority = 'KITCHEN' where username = 'Sunil'"));
    }

    /** A service that is not final: the method-security proxy is a subclass. */
    public static class Checks {
        @PreAuthorize("hasAuthority('CUSTOMER')")
        public String customerOnly() {
            return "method hasAuthority(CUSTOMER) passed";
        }

        @PreAuthorize("hasPermission(#customer, 'READ')")
        public String aclBill(CustomerEntity customer) {
            return "acl-bill " + customer.getName();
        }
    }

    @Bean
    Checks probeChecks() {
        return new Checks();
    }

    @RestController
    static class Routes {
        private final Checks checks;
        private final CustomerEntityRepository customers;
        private final org.springframework.beans.factory.ObjectProvider<AclCache> aclCache;

        Routes(Checks checks, CustomerEntityRepository customers, org.springframework.beans.factory.ObjectProvider<AclCache> aclCache) {
            this.checks = checks;
            this.customers = customers;
            this.aclCache = aclCache;
        }

        /** Empties the ACL cache (the seed's updateAcl calls fill it), so the next check is a cold one. */
        @GetMapping(value = "/probe/s5b/aclclear", produces = "text/plain")
        String aclClear() {
            AclCache c = aclCache.getIfAvailable();
            if (c == null) {
                return "no ACL cache";
            }
            c.clearCache();
            return "ACL cache cleared";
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

        @GetMapping(value = "/probe/s5b/acl/{name}", produces = "text/plain")
        String acl(@PathVariable String name) {
            CustomerEntity c = customers.findByName(name)
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "no customer named " + name));
            return checks.aclBill(c);
        }
    }

    @Bean
    @ConditionalOnExpression("'${probe.s5b.acl:off}' == 'handler' or '${probe.s5b.acl:off}' == 'handlerh'")
    static MethodSecurityExpressionHandler probeExpressionHandler(@Lazy PermissionEvaluator evaluator, Environment env,
                                                                 org.springframework.beans.factory.ObjectProvider<RoleHierarchy> hierarchy) {
        DefaultMethodSecurityExpressionHandler h = new DefaultMethodSecurityExpressionHandler();
        h.setPermissionEvaluator(evaluator);
        if ("handlerh".equals(env.getProperty("probe.s5b.acl"))) {   // the handler given the hierarchy bean too
            hierarchy.ifAvailable(h::setRoleHierarchy);
        }
        return h;
    }

    // ---- unit 33: spring-security-acl ----
    @Configuration(proxyBeanMethods = false)
    @ConditionalOnExpression("'${probe.s5b.acl:off}' != 'off'")
    static class Acl {
        @Value("${probe.s5b.acl}")
        String mode;

        @Bean
        AclAuthorizationStrategy probeAclAuthorization() {
            return new AclAuthorizationStrategyImpl(new SimpleGrantedAuthority("OWNER"));
        }

        @Bean
        PermissionGrantingStrategy probePermissionGranting() {
            return new DefaultPermissionGrantingStrategy(new ConsoleAuditLogger());
        }

        @Bean
        AclCache probeAclCache(PermissionGrantingStrategy grants, AclAuthorizationStrategy admin) {
            return new SpringCacheBasedAclCache(new ConcurrentMapCache("probe-acl"), grants, admin);
        }

        @Bean
        LookupStrategy probeAclLookup(DataSource ds, AclCache cache, AclAuthorizationStrategy admin, PermissionGrantingStrategy grants) {
            return new BasicLookupStrategy(ds, "nocache".equals(mode) ? null : cache, admin, grants);
        }

        @Bean
        JdbcMutableAclService probeAclService(DataSource ds, LookupStrategy lookup, AclCache cache) {
            JdbcMutableAclService s = new JdbcMutableAclService(ds, lookup, cache);
            if (!"defaultid".equals(mode)) {
                s.setClassIdentityQuery("select max(id) from acl_class");
                s.setSidIdentityQuery("select max(id) from acl_sid");
            }
            return s;
        }

        @Bean
        PermissionEvaluator probePermissionEvaluator(JdbcMutableAclService acls) {
            return new AclPermissionEvaluator(acls);
        }

        /** One ACL per customer row: the customer may READ it; probe.s5b.share adds one READ entry for another user. */
        @Bean
        ApplicationRunner probeAclSeed(JdbcMutableAclService acls, CustomerEntityRepository customers, PlatformTransactionManager transactionManager,
                                       JdbcTemplate jdbc, Environment env) {
            return args -> {
                String[] share = env.getProperty("probe.s5b.share", "").split(":");
                SecurityContextHolder.getContext().setAuthentication(UsernamePasswordAuthenticationToken.authenticated("Asha", null,
                        List.of(new SimpleGrantedAuthority("OWNER"))));
                try {
                    Runnable work = () -> {
                        for (CustomerEntity c : customers.findAll()) {
                            MutableAcl acl = acls.createAcl(new ObjectIdentityImpl(CustomerEntity.class, c.getId()));
                            acl.insertAce(acl.getEntries().size(), BasePermission.READ, new PrincipalSid(c.getName()), true);
                            if (share.length == 2 && share[0].equals(c.getName())) {
                                acl.insertAce(acl.getEntries().size(), BasePermission.READ, new PrincipalSid(share[1]), true);
                            }
                            acls.updateAcl(acl);
                        }
                    };
                    if ("notx".equals(mode)) {
                        work.run();
                    } else {
                        new TransactionTemplate(transactionManager).executeWithoutResult(t -> work.run());
                    }
                } finally {
                    SecurityContextHolder.clearContext();
                }
                System.out.println("PROBE-S5B acl rows: acl_sid " + jdbc.queryForObject("select count(*) from acl_sid", Long.class)
                        + " · acl_class " + jdbc.queryForObject("select count(*) from acl_class", Long.class)
                        + " · acl_object_identity " + jdbc.queryForObject("select count(*) from acl_object_identity", Long.class)
                        + " · acl_entry " + jdbc.queryForObject("select count(*) from acl_entry", Long.class));
            };
        }
    }
}
