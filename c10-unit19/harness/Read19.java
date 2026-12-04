package com.tiffinbox.web;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.HexFormat;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Course 10, unit 19 — THE HARNESS'S READER, not TiffinBox: receipts.sh compiles this file beside the anchor's jar and puts it on the run's
 * class path only (it is never in c10-tiffinbox). GET /read19/whoami answers, for a signed-in request, who the request is, the md5 of its
 * session's id (never the id), the class of the session object the servlet API hands out (Tomcat's, or Spring Session's wrapper) and the
 * session's maxInactiveInterval as that session reads it ("session=none" when the request has no session, e.g. a Basic client). The anchor's chain protects it like any other URL (anyRequest().authenticated()).
 */
@RestController
class Read19 {

    @GetMapping("/read19/whoami")
    String whoami(Authentication who, HttpServletRequest request) throws Exception {
        HttpSession s = request.getSession(false);
        if (s == null) {
            return "principal=" + who.getName() + " session=none\n";
        }
        byte[] d = MessageDigest.getInstance("MD5").digest(s.getId().getBytes(StandardCharsets.UTF_8));
        return "principal=" + who.getName() + " session-md5=" + HexFormat.of().formatHex(d) + " session-class=" + s.getClass().getName()
                + " maxInactiveInterval=" + s.getMaxInactiveInterval() + "\n";
    }
}
