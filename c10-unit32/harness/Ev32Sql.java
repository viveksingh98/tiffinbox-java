package com.tiffinbox.web;

import jakarta.servlet.Filter;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.beans.factory.config.BeanPostProcessor;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.Ordered;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.sql.DataSource;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Proxy;
import java.sql.Connection;
import java.sql.Statement;
import java.util.Map;
import java.util.TreeMap;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;

/**
 * EV32 HARNESS 2026-12-08 - never shipped. The statement counter of unit 32's BLOCK (3): a DATASOURCE PROXY written for the harness
 * (java.lang.reflect.Proxy, no library): a BeanPostProcessor wraps every DataSource bean, so every Connection it hands out - to Hibernate,
 * to JdbcClient, to the sign-in's user lookup - is wrapped, and every Statement / PreparedStatement made on one counts each execute,
 * executeQuery, executeUpdate and executeLargeUpdate call it receives, keyed by its SQL text. A servlet filter placed before every other
 * filter (Spring Security's chain included) takes the difference across each request. GET /ev32/last answers the last counted request's
 * difference (requests under /ev32/ are not counted). (H2's own QUERY_STATISTICS was tried first and read 0 for every request - the
 * first BLOCK run, filed; this proxy replaced it.) Copied into a copy of a tree by mkw.py.
 */
@Configuration(proxyBeanMethods = false)
class Ev32Sql {

    static final AtomicLong TOTAL = new AtomicLong();
    static final Map<String, AtomicLong> BY_SQL = new ConcurrentHashMap<>();
    static volatile String last = "none";

    @Bean
    static BeanPostProcessor ev32DataSourceProxy() {
        return new BeanPostProcessor() {
            @Override
            public Object postProcessAfterInitialization(Object bean, String name) {
                return bean instanceof DataSource ds && !Proxy.isProxyClass(bean.getClass()) ? wrap(ds, DataSource.class, null) : bean;
            }
        };
    }

    @SuppressWarnings("unchecked")
    static <T> T wrap(Object target, Class<T> type, String sql) {
        InvocationHandler h = (proxy, m, args) -> {
            Object r;
            try {
                r = m.invoke(target, args);
            } catch (InvocationTargetException e) {
                throw e.getCause();
            }
            String n = m.getName();
            if (r instanceof Connection c && !(type == Connection.class)) return wrap(c, Connection.class, null);
            if (type == Connection.class && r instanceof Statement s) {
                String text = (n.startsWith("prepare") && args != null && args.length > 0 && args[0] instanceof String q) ? q : null;
                Class<?> st = n.equals("prepareCall") ? java.sql.CallableStatement.class : n.equals("prepareStatement") ? java.sql.PreparedStatement.class : Statement.class;
                return wrap(s, (Class<Object>) st, text);
            }
            if (Statement.class.isAssignableFrom(type) && (n.equals("execute") || n.equals("executeQuery") || n.equals("executeUpdate") || n.equals("executeLargeUpdate"))) {
                String text = sql != null ? sql : (args != null && args.length > 0 && args[0] instanceof String q ? q : "?");
                TOTAL.incrementAndGet();
                BY_SQL.computeIfAbsent(text, k -> new AtomicLong()).incrementAndGet();
            }
            return r;
        };
        return (T) Proxy.newProxyInstance(Ev32Sql.class.getClassLoader(), new Class<?>[]{type}, h);
    }

    static Map<String, Long> snapshot() {
        Map<String, Long> m = new TreeMap<>();
        BY_SQL.forEach((k, v) -> m.put(k, v.get()));
        return m;
    }

    @Bean
    FilterRegistrationBean<Filter> ev32Counter() {
        FilterRegistrationBean<Filter> r = new FilterRegistrationBean<>((req, res, chain) -> {
            String path = ((HttpServletRequest) req).getRequestURI();
            if (path.startsWith("/ev32/") || req.getDispatcherType() != jakarta.servlet.DispatcherType.REQUEST) {
                chain.doFilter(req, res);
                return;
            }
            Map<String, Long> before = snapshot();
            try {
                chain.doFilter(req, res);
            } finally {
                Map<String, Long> after = snapshot();
                long total = 0;
                StringBuilder b = new StringBuilder();
                for (var e : after.entrySet()) {
                    long d = e.getValue() - before.getOrDefault(e.getKey(), 0L);
                    if (d > 0) {
                        total += d;
                        b.append(" | ").append(d).append("x ").append(shape(e.getKey()));
                    }
                }
                last = "statements " + total + b;
            }
        });
        r.setOrder(Ordered.HIGHEST_PRECEDENCE);
        r.addUrlPatterns("/*");
        return r;
    }

    /** The statement's shape: the verb and the tables it names (aliases and columns dropped), so a capture line stays short. */
    static String shape(String sql) {
        String s = sql.replaceAll("\\s+", " ").trim();
        String verb = s.split(" ")[0].toLowerCase();
        java.util.Set<String> tables = new java.util.TreeSet<>();
        var m = java.util.regex.Pattern.compile("(?i)\\b(from|join|into|update)\\s+([A-Za-z_\".]+)").matcher(s);
        while (m.find()) tables.add(m.group(2).replace("\"", "").replaceAll("^(?i)public\\.", "").toLowerCase());
        return verb + " " + String.join("+", tables);
    }

    @RestController
    static final class Last {
        private final Ev32Ways.Dispatch dispatch;

        Last(Ev32Ways.Dispatch dispatch) {
            this.dispatch = dispatch;
        }

        @GetMapping(value = "/ev32/last", produces = "text/plain")
        String last() {
            return last + " · owns() calls so far " + dispatch.ownsCalls();
        }
    }
}
