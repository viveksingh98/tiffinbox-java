package c10probe;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.Ordered;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.filter.OncePerRequestFilter;

/**
 * Course 10 unit 01's harness (harness class path only, never TiffinBox's): the rows witness. GET /probe/rows answers the three tables'
 * row counts, read by a JdbcTemplate over TiffinBox's own DataSource - the second client on H2 (in memory, no psql can reach it), and the
 * cross-check of psql on PostgreSQL. A servlet filter at the highest precedence, so no dispatcher-servlet mapping row is added (the routes
 * census stays TiffinBox's 46) and no TiffinBox filter counts it.
 */
@Configuration(proxyBeanMethods = false)
public class ProbeRows {

    @Bean
    FilterRegistrationBean<OncePerRequestFilter> probeRowsFilter(JdbcTemplate jdbc) {
        OncePerRequestFilter f = new OncePerRequestFilter() {
            @Override
            protected void doFilterInternal(HttpServletRequest req, HttpServletResponse res, jakarta.servlet.FilterChain chain) throws IOException {
                String body = "customer " + count(jdbc, "customer") + " · pause " + count(jdbc, "pause") + " · idempotency_key " + count(jdbc, "idempotency_key");
                res.setContentType("text/plain;charset=UTF-8");
                res.getWriter().write(body);
            }
        };
        FilterRegistrationBean<OncePerRequestFilter> r = new FilterRegistrationBean<>(f);
        r.addUrlPatterns("/probe/rows");
        r.setOrder(Ordered.HIGHEST_PRECEDENCE);
        r.setName("probeRowsFilter");
        return r;
    }

    private static Integer count(JdbcTemplate jdbc, String table) {
        return jdbc.queryForObject("select count(*) from " + table, Integer.class);
    }
}
