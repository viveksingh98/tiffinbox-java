package com.tiffinbox.web;

import org.springframework.core.env.Environment;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;

/**
 * CSRF OFF - an attack copy, never run as TiffinBox. Course 10 unit 36's labelled attack copy (harness, never TiffinBox's).
 * The S6 probe's ProbeS6 (2026-12-08) cut down to its ONE switch for this unit, so the copy changes one thing:
 *   probe.s6.csrf = off          http.csrf(disable)
 * With the property unset apply() returns at once and the chain is unit 35's after byte for byte (29 filters; the forged post 403).
 * harness/mktp36.py copies this file into a copy of before/ and adds ONE line to TiffinBoxSecurity after the webAuthn(...) call:
 *   ProbeS6.apply(http, env);
 * With the switch on, Spring Security's own /login page answers 500 on this pin (the filed WebAuthn NPE frame): the copy signs Asha in
 * without that page (harness/cdp36.mjs writes a same-origin form; harness/u36.sh posts the form fields by curl).
 */
final class ProbeS6 {

    private ProbeS6() {
    }

    static void apply(HttpSecurity http, Environment env) throws Exception {
        if ("off".equals(env.getProperty("probe.s6.csrf", ""))) {
            http.csrf(c -> c.disable());
        }
    }
}
