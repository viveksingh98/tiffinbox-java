package com.tiffinbox.web;

import org.springframework.core.env.Environment;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.csrf.CookieCsrfTokenRepository;
import org.springframework.security.web.csrf.CsrfTokenRequestAttributeHandler;

/**
 * LABELLED HARNESS COPY - Course 10 unit 37 "CSRF with SPAs" (harness, never TiffinBox's). The S6 probe's ProbeS6 (2026-12-08) cut down to
 * its CSRF switch, one start property, so each labelled copy changes one thing against the shipped chain:
 *   probe.s6.csrf = cookie       CookieCsrfTokenRepository.withHttpOnlyFalse(), the default (Xor) request handler    - copy K
 *                 = cookieplain  the same repository + the plain CsrfTokenRequestAttributeHandler                     - copy KP
 *                 = spa          http.csrf(c -> c.spa())                                                              - copy SPA
 *                 = off          http.csrf(disable)                                       - the exercise's wrong answer csrf.disable()
 * With the property unset apply() returns at once and the chain is c10-tiffinbox's byte for byte (29 filters).
 * harness/mktp37.py copies this file into a copy of after/ (= c10-tiffinbox) and adds ONE line to TiffinBoxSecurity after the webAuthn(...) call:
 *   ProbeS6.apply(http, env);
 */
final class ProbeS6 {

    private ProbeS6() {
    }

    static void apply(HttpSecurity http, Environment env) throws Exception {
        switch (env.getProperty("probe.s6.csrf", "")) {
            case "off" -> http.csrf(c -> c.disable());
            case "spa" -> http.csrf(c -> c.spa());
            case "cookie" -> http.csrf(c -> c.csrfTokenRepository(CookieCsrfTokenRepository.withHttpOnlyFalse()));
            case "cookieplain" -> http.csrf(c -> c.csrfTokenRepository(CookieCsrfTokenRepository.withHttpOnlyFalse())
                    .csrfTokenRequestHandler(new CsrfTokenRequestAttributeHandler()));
            default -> { }
        }
    }
}
