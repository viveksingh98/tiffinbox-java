package com.tiffinbox.web;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Course 10, unit 18 — THE LABELLED COPY (c10-unit18/copy/), never TiffinBox's anchor. Its one switch is the copy18.policy property, read in
 * the copy's TiffinBoxSecurity.java; with it absent this copy runs the anchor's chain unchanged (plus the whoami route below).
 */
@Configuration(proxyBeanMethods = false)
class Copy18 {

    /** The exercise's hook: a learner's settings on the copy's chain, compiled in beside the copy (c10-unit18/exercise/). Absent = nothing. */
    @FunctionalInterface
    interface Http18 {
        void apply(HttpSecurity http) throws Exception;
    }

    @RestController
    static class Who {
        /** Who the server thinks this request is, and the md5 of its session id — never the id; "session=none" when it has none. */
        @GetMapping("/copy18/whoami")
        String whoami(Authentication who, HttpServletRequest req) throws Exception {
            var s = req.getSession(false);
            String md5 = "none";
            if (s != null) {
                var d = java.security.MessageDigest.getInstance("MD5").digest(s.getId().getBytes(java.nio.charset.StandardCharsets.US_ASCII));
                md5 = java.util.HexFormat.of().formatHex(d);
            }
            return "principal=" + who.getName() + " session-md5=" + md5 + "\n";
        }
    }
}
