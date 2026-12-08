package com.tiffinbox.web;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerRepository;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.authorization.AuthenticatedAuthorizationManager;
import org.springframework.security.authorization.AuthorizationManager;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.web.access.intercept.RequestAuthorizationContext;
import org.springframework.stereotype.Component;
import org.springframework.stereotype.Service;
import org.springframework.web.context.request.RequestContextHolder;
import org.springframework.web.context.request.ServletRequestAttributes;

import javax.sql.DataSource;
import java.sql.SQLException;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * EV32 HARNESS 2026-12-08 - never shipped. Unit 32's four ways on the REAL route, /api/v1/customers/{name}/bill, in ONE tree (after/ +
 * these files; core32.sh's mkw.py makes the two one-line edits): the request's X-Ev32-Way header picks the way - one thing changed per
 * row, the same tree, the same user, the same request:
 * none = the anchor's own line (customers.findByName), no ownership rule in front · 1 = the SHIPPED request rule (after/'s billOwner(),
 * the path's {name} against the user's name) in front, then the anchor's line · 2a = @PreAuthorize over the argument (SpEL: the name is
 * the user's, or OWNER) · 2b = @PreAuthorize with a bean in SpEL ({@link Owners#owns}: OWNER passes; else the user's app_user row ->
 * customer_id -> that customer's name; it counts its calls) · 3 = a query scoped by the owner (app_user.customer_id), with the owner's
 * branch · 3w = the same query WITHOUT the owner's branch (the exercise's wrong solution). Ways 2a / 2b need method security (on since
 * unit 31) and a class that is not final: {@link BillAccess} is the declared NEW non-final service the harness CustomerBills calls.
 */
final class Ev32Ways {

    private Ev32Ways() {
    }

    static final String HEADER = "X-Ev32-Way";

    private static final String SCOPED = "select c.name, c.meals_per_day, c.price_per_meal, c.meal_type from customer c "
            + "join app_user u on u.customer_id = c.id where c.name = ? and u.username = ?";

    /** Way 1 only when the header says 1; every other row gets what the anchor's catch-all gives (signed in). */
    static AuthorizationManager<RequestAuthorizationContext> rule(AuthorizationManager<RequestAuthorizationContext> way1) {
        AuthorizationManager<RequestAuthorizationContext> signedIn = AuthenticatedAuthorizationManager.authenticated();
        return (who, context) -> "1".equals(context.getRequest().getHeader(HEADER)) ? way1.authorize(who, context) : signedIn.authorize(who, context);
    }

    private static boolean owner(Authentication who) {
        return who.getAuthorities().stream().anyMatch(a -> "OWNER".equals(a.getAuthority()));
    }

    @Component("ev32Owners")
    static class Owners {
        final AtomicInteger calls = new AtomicInteger();
        private final JdbcClient jdbc;

        Owners(DataSource ds) {
            this.jdbc = JdbcClient.create(ds);
        }

        public boolean owns(Authentication who, String name) {
            calls.incrementAndGet();
            if (owner(who)) return true;
            return jdbc.sql("select count(*) from app_user u join customer c on c.id = u.customer_id where u.username = ? and c.name = ?")
                    .param(who.getName()).param(name).query(Long.class).single() > 0;
        }
    }

    /** The declared service: NOT final (a method-security proxy is a subclass). */
    @Service
    static class BillAccess {
        private final CustomerRepository customers;
        private final JdbcClient jdbc;

        BillAccess(CustomerRepository customers, DataSource ds) {
            this.customers = customers;
            this.jdbc = JdbcClient.create(ds);
        }

        public Customer byName(String name) throws SQLException {
            return customers.findByName(name).orElseThrow(() -> new CustomerNotFound(name));
        }

        @PreAuthorize("#name == authentication.name or hasAuthority('OWNER')")
        public Customer way2a(String name) throws SQLException {
            return byName(name);
        }

        @PreAuthorize("@ev32Owners.owns(authentication, #name)")
        public Customer way2b(String name) throws SQLException {
            return byName(name);
        }

        public Customer way3(String name, Authentication who) throws SQLException {
            if (owner(who)) return byName(name);
            return scoped(name, who);
        }

        public Customer way3w(String name, Authentication who) {
            return scoped(name, who);
        }

        private Customer scoped(String name, Authentication who) {
            return jdbc.sql(SCOPED).param(name).param(who.getName())
                    .query((rs, i) -> new Customer(rs.getString(1), rs.getInt(2), rs.getInt(3), rs.getString(4)))
                    .optional().orElseThrow(() -> new CustomerNotFound(name));
        }
    }

    @Component("ev32Dispatch")
    static class Dispatch {
        private final BillAccess access;
        private final Owners owners;

        Dispatch(BillAccess access, Owners owners) {
            this.access = access;
            this.owners = owners;
        }

        int ownsCalls() {
            return owners.calls.get();
        }

        public Customer customer(String name) throws SQLException {
            var attrs = (ServletRequestAttributes) RequestContextHolder.getRequestAttributes();
            String way = attrs == null ? null : attrs.getRequest().getHeader(HEADER);
            Authentication who = SecurityContextHolder.getContext().getAuthentication();
            return switch (way == null ? "none" : way) {
                case "2a" -> access.way2a(name);
                case "2b" -> access.way2b(name);
                case "3" -> access.way3(name, who);
                case "3w" -> access.way3w(name, who);
                default -> access.byName(name);
            };
        }
    }
}
