package c10u14;

import java.util.Arrays;
import java.util.Map;
import java.util.stream.Collectors;
import org.springframework.context.ApplicationContext;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.authentication.AuthenticationTrustResolver;
import org.springframework.security.authentication.AuthenticationTrustResolverImpl;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * c10-unit14's harness - never TiffinBox's, never in its jar; on the class path by the receipt, named by --spring.main.sources.
 * /probe/whoami: who the request is signed in as - the name, the authorities (a factor by its NAME only, never its issuedAt), the
 * token's class and the principal's class (LdapUserDetailsImpl = the directory answered; User = the table), Spring Security's
 * remember-me / fully-authenticated verdicts. /probe/directory: the LDAP context sources in this JVM's context (bean names and
 * classes) and whether Boot's LDAP auto-configuration is on the class path - the `default` beat. Both need a signed-in request.
 */
@Configuration(proxyBeanMethods = false)
public class U14Ctx {

    static final AuthenticationTrustResolver TRUST = new AuthenticationTrustResolverImpl();

    @RestController
    public static class Probe {
        final ApplicationContext context;
        Probe(ApplicationContext context) { this.context = context; }

        @GetMapping("/probe/whoami")
        Map<String, Object> whoami() {
            Authentication a = SecurityContextHolder.getContext().getAuthentication();
            Map<String, Object> m = new java.util.LinkedHashMap<>();
            m.put("name", a.getName());
            m.put("authorities", a.getAuthorities().stream().map(GrantedAuthority::getAuthority).sorted().collect(Collectors.joining(",", "[", "]")));
            m.put("token", a.getClass().getSimpleName());
            m.put("principal", a.getPrincipal() == null ? "null" : a.getPrincipal().getClass().getSimpleName());
            m.put("rememberMe", TRUST.isRememberMe(a));
            m.put("fullyAuthenticated", TRUST.isFullyAuthenticated(a));
            return m;
        }

        @GetMapping("/probe/directory")
        Map<String, Object> directory() throws Exception {
            Map<String, Object> m = new java.util.LinkedHashMap<>();
            Class<?> cs = Class.forName("org.springframework.ldap.core.ContextSource");
            m.put("contextSources", Arrays.stream(context.getBeanNamesForType(cs)).sorted()
                    .map(n -> n + ":" + context.getType(n).getSimpleName()).collect(Collectors.joining(",", "[", "]")));
            m.put("bootLdapAutoConfigurationOnClassPath", present("org.springframework.boot.ldap.autoconfigure.LdapAutoConfiguration"));
            m.put("springSecurityLdapOnClassPath", present("org.springframework.security.ldap.DefaultSpringSecurityContextSource"));
            m.put("unboundidOnClassPath", present("com.unboundid.ldap.listener.InMemoryDirectoryServer"));
            m.put("authenticationManagerBeans", Arrays.stream(context.getBeanNamesForType(org.springframework.security.authentication.AuthenticationManager.class)).sorted()
                    .collect(Collectors.joining(",", "[", "]")));
            return m;
        }

        static boolean present(String c) {
            try { Class.forName(c, false, U14Ctx.class.getClassLoader()); return true; } catch (ClassNotFoundException e) { return false; }
        }
    }
}
