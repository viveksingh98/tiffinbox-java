package com.tiffinbox.web;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.WebSecurityCustomizer;
import org.springframework.security.config.annotation.web.configurers.SessionManagementConfigurer;
import org.springframework.security.core.Authentication;
import org.springframework.security.web.firewall.StrictHttpFirewall;
import org.springframework.security.web.session.HttpSessionEventPublisher;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Course 10, unit 16 — THE LABELLED COPY (c10-unit16/copy/), never TiffinBox's anchor. Each switch is a copy16.* property; with none
 * given this copy runs the anchor's chain unchanged (plus the whoami route below). The receipts start it with one switch changed at a time.
 */
@Configuration(proxyBeanMethods = false)
class Copy16 {

    /** copy16.allow-semicolon=true: the copy's relaxing of StrictHttpFirewall's ';' rule (the anchor keeps the firewall strict). */
    @Bean
    @ConditionalOnProperty(name = "copy16.allow-semicolon", havingValue = "true")
    WebSecurityCustomizer copy16RelaxedFirewall() {
        StrictHttpFirewall fw = new StrictHttpFirewall();
        fw.setAllowSemicolon(true);
        return web -> web.httpFirewall(fw);
    }

    /** copy16.publisher=true: the servlet container's session ends reach Spring Security's session registry. */
    @Bean
    @ConditionalOnProperty(name = "copy16.publisher", havingValue = "true")
    static HttpSessionEventPublisher copy16Publisher() {
        return new HttpSessionEventPublisher();
    }

    /** The exercise's hook: a learner's session settings, compiled in beside the copy (c10-unit16/exercise/). Absent = nothing. */
    interface Sessions16 extends Customizer<SessionManagementConfigurer<HttpSecurity>> {
    }

    @RestController
    static class Who {
        /** The server's end of "the id before and after": the principal and the md5 of the session id — never the id. */
        @GetMapping("/copy16/whoami")
        String whoami(Authentication who, HttpServletRequest req) throws Exception {
            var s = req.getSession(false);
            String md5 = "none";
            if (s != null) {
                var d = java.security.MessageDigest.getInstance("MD5").digest(s.getId().getBytes(java.nio.charset.StandardCharsets.US_ASCII));
                md5 = java.util.HexFormat.of().formatHex(d);
            }
            return "principal=" + who.getName() + " session-md5=" + md5
                    + " session-class=" + (s == null ? "-" : s.getClass().getName())
                    + " maxInactiveInterval=" + (s == null ? "-" : s.getMaxInactiveInterval()) + "\n";
        }
    }
}
