package com.tiffinbox.web;

import com.tiffinbox.Customer;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * EV31 HARNESS 2026-12-07 — never shipped. Copied into a copy of after/ by core31.sh and exercise/check.sh: ONE route over the SHIPPED
 * bean CustomerDirectory (or the learner's copy of it), so the hook runs through the anchor's own @PostFilter method, not the probe's.
 * The route itself carries no annotation (anyRequest().authenticated() covers it).
 */
@RestController
final class ProbeS31 {
    private final CustomerDirectory directory;

    ProbeS31(CustomerDirectory directory) {
        this.directory = directory;
    }

    @GetMapping(value = "/probe/s31/visible", produces = "text/plain")
    String visible() throws Exception {
        return "visible " + directory.visibleCustomers().stream().map(Customer::name).toList();
    }
}
