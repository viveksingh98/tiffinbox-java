package com.tiffinbox.web;

import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

/**
 * c10-unit14's copy of c10-unit11's RECEIPT-ONLY route (byte-equal below this comment's first line) - the course's harness, never TiffinBox's: it lives in c10-unit11/harness/src (never src/main, never in
 * the jar), it exists only when the receipt puts it on the class path AND activates the profile "receipt", and only the OWNER may use it.
 * It is in TiffinBox's package because TiffinBox's outbox is package-private. GET /receipt/outbox/{name} takes (and so removes) the code
 * the outbox holds for that name - the receipt writes the body straight into a 600 file and never prints it; GET /receipt/outbox-size is
 * how many codes the outbox holds. Anyone signed in who is not the OWNER gets 403 (the line marked RULE - the receipts' route plant
 * removes exactly that line and shows Ravi reading a code).
 */
@Configuration(proxyBeanMethods = false)
@Profile("receipt")
public class ReceiptOutbox {

    static boolean owner(Authentication a) {
        return a != null && a.getAuthorities().stream().anyMatch(g -> "OWNER".equals(g.getAuthority()));
    }

    @RestController
    @Profile("receipt")
    public static class Route {
        private final TiffinBoxCodes.TiffinBoxOutbox outbox;
        Route(TiffinBoxCodes.TiffinBoxOutbox outbox) { this.outbox = outbox; }

        @GetMapping(value = "/receipt/outbox/{name}", produces = MediaType.TEXT_PLAIN_VALUE)
        ResponseEntity<String> take(@PathVariable("name") String name, Authentication a) {
            if (!owner(a)) return ResponseEntity.status(403).body("the OWNER only\n");   // RULE
            return outbox.take(name).map(ResponseEntity::ok).orElseGet(() -> ResponseEntity.status(404).body("no code for that name\n"));
        }

        @GetMapping(value = "/receipt/outbox-size", produces = MediaType.TEXT_PLAIN_VALUE)
        ResponseEntity<String> size(Authentication a) {
            if (!owner(a)) return ResponseEntity.status(403).body("the OWNER only\n");
            return ResponseEntity.ok(outbox.size() + "\n");
        }
    }
}
