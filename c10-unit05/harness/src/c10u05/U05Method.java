package c10u05;

import org.springframework.context.annotation.Configuration;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * Course 10, unit 05 — THE HARNESS'S {@code @PreAuthorize} handler (labelled; never TiffinBox's — method security is unit 31's). One route,
 * {@code GET /c10u05/owner-only}, behind the same authority the request rule wants for {@code /revenue}: OWNER. It exists only to show
 * which denials are published without a publisher bean and which are not. Ported from BLUE C10-S1's ProbeMethod (u05m.sh).
 */
@Configuration(proxyBeanMethods = false)
@EnableMethodSecurity
public class U05Method {

    @RestController
    public static class OwnerOnly {
        @GetMapping("/c10u05/owner-only")
        @PreAuthorize("hasAuthority('OWNER')")
        public String ownerOnly() {
            return "the handler ran";
        }
    }
}
