package com.tiffinbox.web;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.http.MediaType;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.header.writers.ReferrerPolicyHeaderWriter;
import org.springframework.web.servlet.function.RouterFunction;
import org.springframework.web.servlet.function.RouterFunctions;
import org.springframework.web.servlet.function.ServerResponse;

/**
 * HARNESS - a page TiffinBox never serves (Course 10 unit 39, ev39 2026-12-09). = the S6B probe's ProbeS6B cut to unit 39's switches (the
 * unit-40 TLS switches removed) plus ONE value added: probe.s6.frame=sameorigin (the exercise's wrong answer, ev39 BLOCK (6)). Every switch is
 * a start property; with none set the chain is the tree's own (apply() returns with no change, no bean below is created). A copy started with
 * any switch is a LABELLED HARNESS COPY, never TiffinBox.
 *   probe.s6.csp = POLICY          http.headers(h -> h.contentSecurityPolicy(c -> c.policyDirectives(POLICY)))
 *   probe.s6.frame = off           http.headers(h -> h.frameOptions(f -> f.disable()))       (the framing control)
 *   probe.s6.frame = sameorigin    http.headers(h -> h.frameOptions(f -> f.sameOrigin()))    (the exercise's wrong answer)
 *   probe.s6.nosniff = off         http.headers(h -> h.contentTypeOptions(c -> c.disable()))
 *   probe.s6.referrer = POLICY     http.headers(h -> h.referrerPolicy(r -> r.policy(POLICY)))   (e.g. same-origin)
 *   probe.s6.permissions = POLICY  http.headers(h -> h.permissionsPolicyHeader(p -> p.policy(POLICY)))
 *   probe.s6.page = on             GET /probe39/page (the LABELLED harness page: one inline script, one script element whose answer is
 *                                  text/plain) and GET /probe39/typed (that text/plain answer)
 */
@Configuration(proxyBeanMethods = false)
class ProbeS6B {

    static void apply(HttpSecurity http, Environment env) throws Exception {
        String csp = env.getProperty("probe.s6.csp");
        if (csp != null && !csp.isBlank()) {
            http.headers(h -> h.contentSecurityPolicy(c -> c.policyDirectives(csp)));
        }
        if ("off".equals(env.getProperty("probe.s6.frame"))) {
            http.headers(h -> h.frameOptions(f -> f.disable()));
        }
        if ("sameorigin".equals(env.getProperty("probe.s6.frame"))) {
            http.headers(h -> h.frameOptions(f -> f.sameOrigin()));
        }
        if ("off".equals(env.getProperty("probe.s6.nosniff"))) {
            http.headers(h -> h.contentTypeOptions(c -> c.disable()));
        }
        String referrer = env.getProperty("probe.s6.referrer");
        if (referrer != null && !referrer.isBlank()) {
            http.headers(h -> h.referrerPolicy(r -> r.policy(ReferrerPolicyHeaderWriter.ReferrerPolicy.get(referrer))));
        }
        String permissions = env.getProperty("probe.s6.permissions");
        if (permissions != null && !permissions.isBlank()) {
            http.headers(h -> h.permissionsPolicyHeader(p -> p.policy(permissions)));
        }
    }

    @Bean
    @ConditionalOnProperty(name = "probe.s6.page", havingValue = "on")
    RouterFunction<ServerResponse> probeS6BPage() {
        String page = """
                <!DOCTYPE html>
                <html><head><title>probe39 page loaded</title></head>
                <body><h1>HARNESS - a labelled page, never TiffinBox's</h1>
                <script>document.title = 'probe39 inline script ran';</script>
                <script src="/probe39/typed"></script>
                </body></html>
                """;
        return RouterFunctions.route()
                .GET("/probe39/page", r -> ServerResponse.ok().contentType(MediaType.TEXT_HTML).body(page))
                .GET("/probe39/typed", r -> ServerResponse.ok().contentType(MediaType.TEXT_PLAIN).body("window.probe39typed = 'executed';\n"))
                .build();
    }
}
