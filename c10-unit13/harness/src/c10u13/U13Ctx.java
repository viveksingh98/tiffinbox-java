package c10u13;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.event.EventListener;
import org.springframework.security.authentication.AuthenticationTrustResolver;
import org.springframework.security.authentication.AuthenticationTrustResolverImpl;
import org.springframework.security.authentication.event.AbstractAuthenticationEvent;
import org.springframework.security.authentication.event.AbstractAuthenticationFailureEvent;
import org.springframework.security.authentication.event.LogoutSuccessEvent;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Component;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * c10-unit13's harness - never TiffinBox's, never in its jar; on the class path by the receipt, named by --spring.main.sources.
 * Two routes a receipt reads: /probe/whoami (who the request is signed in as - the name, the authorities with a factor's issuedAt
 * printed as its NAME only (FACTOR_OTT, FACTOR_PASSWORD), the token's class, and Spring Security's AuthenticationTrustResolver verdicts: remember-me? fully
 * authenticated?) and /probe/events (every authentication event since the last read, by class and the token's class - never a value).
 * Both need a signed-in request (TiffinBox's rule: anyRequest().authenticated()).
 */
@Configuration(proxyBeanMethods = false)
public class U13Ctx {

    static final AuthenticationTrustResolver TRUST = new AuthenticationTrustResolverImpl();

    static String authorities(Authentication a) {
        return a.getAuthorities().stream().map(GrantedAuthority::getAuthority).sorted().collect(Collectors.joining(",", "[", "]"));
    }

    @Component
    public static class Events {
        static final List<String> SEEN = new ArrayList<>();
        @EventListener void any(AbstractAuthenticationEvent e) {
            String s = e.getClass().getSimpleName() + "(" + e.getAuthentication().getClass().getSimpleName()
                    + (e instanceof AbstractAuthenticationFailureEvent f ? ", " + f.getException().getClass().getSimpleName() : "")
                    + (e instanceof LogoutSuccessEvent ? "" : ", " + e.getAuthentication().getName()) + ")";
            synchronized (SEEN) { SEEN.add(s); }
        }
    }

    @RestController
    public static class Probe {
        @GetMapping("/probe/whoami")
        Map<String, Object> whoami() {
            Authentication a = SecurityContextHolder.getContext().getAuthentication();
            Map<String, Object> m = new java.util.LinkedHashMap<>();
            m.put("name", a.getName());
            m.put("authorities", authorities(a));
            m.put("token", a.getClass().getSimpleName());
            m.put("rememberMe", TRUST.isRememberMe(a));
            m.put("fullyAuthenticated", TRUST.isFullyAuthenticated(a));
            return m;
        }

        /** The events since the last read (this request's own sign-in included - it runs before the handler), then cleared. */
        @GetMapping("/probe/events")
        List<String> events() { synchronized (Events.SEEN) { List<String> l = new ArrayList<>(Events.SEEN); Events.SEEN.clear(); return l; } }
    }
}
