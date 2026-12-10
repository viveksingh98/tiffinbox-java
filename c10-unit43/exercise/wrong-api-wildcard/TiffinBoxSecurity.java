package com.tiffinbox.web;

import jakarta.servlet.DispatcherType;
import org.springframework.boot.security.autoconfigure.web.servlet.PathRequest;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.factory.PasswordEncoderFactories;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;

/**
 * Course 10, unit 04: TiffinBox's own filter chain and its first two users. Declaring a {@code SecurityFilterChain} bean makes Boot's
 * default chain (unit 02's) and Actuator's back off; declaring a {@code UserDetailsService} makes Boot's generated user back off.
 *
 * <p>The rules, first match wins: the error dispatch is permitted, so the status the chain decided reaches the client with Boot's error
 * body (a CSRF refusal reads 403, not 401); health, the sign-in page and the static resources answer anyone; {@code POST /shutdown} and
 * the owner's pages and Actuator need the authority OWNER (the shutdown still wants its token and a CSRF token); everything else -
 * the customer pages, Course 9's API, springdoc included - for anyone signed in. Form login and HTTP Basic; CSRF stays on (S10.22);
 * no CORS (none is declared, so the chain has no CorsFilter).
 *
 * <p>Course 10, unit 08: the users are the rows of app_user (V8), read on every sign-in; a row with no hash gets {@code {bcrypt}} of its
 * config-tree file ({@code secrets/tiffinbox/users/<lower-case name>}, never committed) at start - only Asha and Ravi have one.
 *
 * <p>Course 10, unit 09: remember-me (hash-based: the cookie holds the name, an expiry and a signature made with a key); the key is the
 * config tree's {@code secrets/tiffinbox/remember-me-key} - generated for each run, never committed; without it the start stops.
 *
 * <p>Course 10, unit 11: one-time-code sign-in - the token store, generation, submit page and filter are Spring Security's
 * {@code oneTimeTokenLogin()}; the outbox and the provider (which checks the account's status) are TiffinBox's ({@link TiffinBoxCodes}).
 *
 * <p>Course 10, unit 12: {@code POST /shutdown} and the Actuator want a second factor, TiffinBox's TOTP ({@link TiffinBoxTotp}).
 *
 * <p>Course 10, unit 31: method security is on - {@code @PreAuthorize} / {@code @PostAuthorize} / {@code @PreFilter} / {@code @PostFilter}
 * are read only with {@code @EnableMethodSecurity}; it adds no filter to the chain. The one annotated method is
 * {@link CustomerDirectory#visibleCustomers()} (a service, not final: the proxy is a subclass).
 *
 * <p>Course 10, unit 32: ownership - a customer's bill, and the link to it, are that customer's, or the owner's: a request rule over the
 * path's {@code {name}} ({@link #billOwner()}) on {@code /api/v1/customers/{name}/bill} and {@code .../bill-link}, written above the catch-all.
 * {@code CustomerBills} stays {@code final} (a request rule needs no proxy). The signed download ({@code .../bill/signed}) is not ruled per
 * name: its link is its own proof (its signature over the path and its expiry, checked in {@code CustomerBills}), and only the ruled mint
 * gives one out.
 *
 * <p>Course 10, unit 34: the kitchen has its own login - {@code /kitchen} is ruled {@code hasAuthority("KITCHEN")} on its own line (taken out
 * of the owner line), the kitchen user is the row V9 adds (Kiran, no customer row; its password from the config tree like the others), and one
 * {@link #roleHierarchy()} bean, {@code OWNER > KITCHEN}, keeps the owner's kitchen page: the request rules built by this DSL and method security
 * read the bean. The hand-built managers ({@link #ownerWithTwoFactors()}, {@link #billOwner()}) do not read it; they ask for OWNER, the top.
 *
 * <p>Course 10, unit 39: one {@code headers(...)} call adds two header lines to every answer - {@code Content-Security-Policy:
 * frame-ancestors 'none'} and {@code Referrer-Policy: same-origin}; the pin's defaults stay (X-Frame-Options DENY, nosniff,
 * X-XSS-Protection 0, the no-store cache trio). No {@code default-src} / {@code script-src}: Spring Security's own sign-in page carries an
 * inline script (the passkey button's), so such a policy stops that button; the policy shipped here stops framing only.
 */
@Configuration(proxyBeanMethods = false)
@org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity
class TiffinBoxSecurity {

    @Bean
    SecurityFilterChain tiffinBoxChain(HttpSecurity http, UserDetailsService users,
            org.springframework.security.authentication.ott.OneTimeTokenService codes,
            org.springframework.security.web.authentication.ott.OneTimeTokenGenerationSuccessHandler toOutbox,
            @org.springframework.beans.factory.annotation.Value("${tiffinbox.remember-me-key}") String rememberMeKey,
            org.springframework.core.env.Environment env,
            @org.springframework.beans.factory.annotation.Value("${tiffinbox.webauthn.origin:http://localhost:8080}") String passkeyOrigin,
            @org.springframework.beans.factory.annotation.Qualifier("directorySignIn") org.springframework.beans.factory.ObjectProvider<org.springframework.security.authentication.AuthenticationManager> directory,
            org.springframework.beans.factory.ObjectProvider<org.springframework.security.oauth2.client.registration.ClientRegistrationRepository> registrations,
            org.springframework.beans.factory.ObjectProvider<org.springframework.security.oauth2.jwt.JwtDecoder> jwts,
            org.springframework.beans.factory.ObjectProvider<org.springframework.security.oauth2.server.resource.introspection.OpaqueTokenIntrospector> introspectors) throws Exception {
        // BLUE C10-S2 candidate (U14): with the `ldap` profile the directory is THE sign-in (an AuthenticationManager bean alone is not used - measured)
        directory.ifAvailable(http::authenticationManager);
        http.authorizeHttpRequests(a -> a
                .dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()
                .requestMatchers("/actuator/health", "/actuator/health/**", "/login", "/login/ott", "/ott/generate").permitAll()
                .requestMatchers(PathRequest.toStaticResources().atCommonLocations()).permitAll()
                // Course 10, unit 12: the owner's destructive act and the owner's Actuator want two factors - the password AND TiffinBox's TOTP
                .requestMatchers(HttpMethod.POST, "/shutdown").access(ownerWithTwoFactors())
                .requestMatchers("/actuator/**").access(ownerWithTwoFactors())
                .requestMatchers("/revenue", "/dashboard").hasAuthority("OWNER")
                // Course 10, unit 34: the kitchen's own authority; the owner reaches it through roleHierarchy() (OWNER > KITCHEN)
                .requestMatchers("/kitchen").hasAuthority("KITCHEN")
                .requestMatchers("/api/v1/**").hasAuthority("OWNER")
                // Course 10, unit 32: a customer's bill and its link - the customer named in the path, or the owner
                .requestMatchers("/api/v1/customers/{name}/bill", "/api/v1/customers/{name}/bill-link").access(billOwner())
                // Course 10, unit 35: a customer's record, his pauses and their reads - the customer named in the path, or the owner. GET
                // only on the read line: a rule without a method would answer the PATCH first (unit 29's first match)
                .requestMatchers(HttpMethod.GET, "/api/v1/customers/{name}", "/api/v1/customers/{name}/pauses/{id}").access(billOwner())
                .requestMatchers(HttpMethod.POST, "/api/v1/customers/{name}/pauses").access(billOwner())
                // Course 10, unit 35: a customer patches his own row (the price is the owner's - CustomerPatches); the owner any row
                .requestMatchers(HttpMethod.PATCH, "/api/v1/customers/{name}").access(billOwner())
                // Course 10, unit 35: adding customers, the old list and the billing runs are the owner's
                .requestMatchers(HttpMethod.POST, "/customers", "/customers/import", "/api/v1/billing-runs").hasAuthority("OWNER")
                .requestMatchers(HttpMethod.GET, "/customers", "/api/v1/billing-runs/{id}").hasAuthority("OWNER")
                .anyRequest().authenticated())
            // Course 10, unit 12: a missing FACTOR_TOTP sends the signed-in owner to the code page, not to a 403
            .exceptionHandling(e -> e.defaultDeniedHandlerForMissingAuthority(
                    new org.springframework.security.web.authentication.LoginUrlAuthenticationEntryPoint("/login/totp"), TiffinBoxTotp.FACTOR_TOTP))
            .addFilterBefore(new TiffinBoxTotp.TotpFilter(new TiffinBoxTotp.TotpProvider(env, java.time.Clock.systemUTC())),
                    org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter.class)
            .addFilterAfter(new TiffinBoxTotp.TotpPageFilter(), org.springframework.security.web.access.intercept.AuthorizationFilter.class)
            // Course 10, unit 39: two header lines on every answer, beside the pin's defaults (X-Frame-Options: DENY, nosniff, the no-store trio):
            // CSP frame-ancestors 'none' (no page may frame TiffinBox - Chrome refuses in the policy's words) and Referrer-Policy same-origin
            // (no Referer leaves for another site). No default-src / script-src: Spring Security's own sign-in page carries an inline script
            .headers(h -> h
                    .contentSecurityPolicy(c -> c.policyDirectives("frame-ancestors 'none'"))
                    .referrerPolicy(r -> r.policy(org.springframework.security.web.header.writers.ReferrerPolicyHeaderWriter.ReferrerPolicy.SAME_ORIGIN)))
            .formLogin(Customizer.withDefaults())
            .httpBasic(Customizer.withDefaults())
            // Course 10, unit 09: hash-based remember-me; its key is the config tree's secrets/tiffinbox/remember-me-key, never committed
            .rememberMe(r -> r.key(rememberMeKey.strip()).userDetailsService(users))
            // Course 10, unit 11: TiffinBox's one-time code - Spring Security's oneTimeTokenLogin(), TiffinBox's own provider (through the DSL)
            .oneTimeTokenLogin(o -> o.tokenService(codes).tokenGenerationSuccessHandler(toOutbox).authenticationProvider(new TiffinBoxCodes.TiffinBoxCodeProvider(codes, users)))
            // BLUE C10-S2 candidate (U13): passkeys - the relying party is a NAME (localhost), never an address; repositories in memory
            .webAuthn(w -> w.rpName("TiffinBox").rpId("localhost").allowedOrigins(passkeyOrigin));
        // Course 10, unit 21: "Sign in with" a provider - only where registrations exist (the profile "oauth2"); the default run has none
        if (registrations.getIfAvailable() != null) {
            http.oauth2Login(Customizer.withDefaults());
            // Course 10, unit 23: sign out at the provider too - the logout goes through its end_session_endpoint, then back to /login?logout
            var oidcLogout = new org.springframework.security.oauth2.client.oidc.web.logout.OidcClientInitiatedLogoutSuccessHandler(registrations.getIfAvailable());
            oidcLogout.setPostLogoutRedirectUri("{baseUrl}/login?logout");
            http.logout(l -> l.logoutSuccessHandler(oidcLogout));
        }
        // Course 10, unit 25: bearer tokens on the API - only where a JwtDecoder exists (the profile "resource-server"); the default run has none
        if (jwts.getIfAvailable() != null) {
            http.oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()));
        }
        // Course 10, unit 26: or opaque tokens, asked about at the provider's introspection endpoint - only where an OpaqueTokenIntrospector exists
        // (the profile "opaque"); the DSL takes one of jwt / opaqueToken, so a JwtDecoder wins when both are configured
        else if (introspectors.getIfAvailable() != null) {
            http.oauth2ResourceServer(o -> o.opaqueToken(Customizer.withDefaults()));
        }
        return http.build();
    }

    /** Course 10, unit 12: OWNER first (Ravi's refusal stays a plain 403), then both factors - the decision names the missing one. */
    static org.springframework.security.authorization.AuthorizationManager<org.springframework.security.web.access.intercept.RequestAuthorizationContext> ownerWithTwoFactors() {
        var owner = org.springframework.security.authorization.AuthorityAuthorizationManager
                .<org.springframework.security.web.access.intercept.RequestAuthorizationContext>hasAuthority("OWNER");
        var factors = org.springframework.security.authorization.AllRequiredFactorsAuthorizationManager
                .<org.springframework.security.web.access.intercept.RequestAuthorizationContext>builder()
                .requireFactor(f -> f.passwordAuthority()).requireFactor(f -> f.authority(TiffinBoxTotp.FACTOR_TOTP)).build();
        return (who, context) -> {
            var first = owner.authorize(who, context);
            return (first == null || !first.isGranted()) ? first : factors.authorize(who, context);
        };
    }

    /** Course 10, unit 32: a signed-in user (never the anonymous one) whose name is the path's {name}, or who holds OWNER. */
    static org.springframework.security.authorization.AuthorizationManager<org.springframework.security.web.access.intercept.RequestAuthorizationContext> billOwner() {
        var signedIn = new org.springframework.security.authentication.AuthenticationTrustResolverImpl();
        return (who, context) -> {
            var user = who.get();
            if (!signedIn.isAuthenticated(user)) {
                return new org.springframework.security.authorization.AuthorizationDecision(false);
            }
            boolean owner = user.getAuthorities().stream().anyMatch(a -> "OWNER".equals(a.getAuthority()));
            return new org.springframework.security.authorization.AuthorizationDecision(owner || user.getName().equals(context.getVariables().get("name")));
        };
    }

    /** Course 10, unit 34: OWNER implies KITCHEN - written with no prefix, as TiffinBox's authorities are stored (unit 30). */
    @Bean
    static org.springframework.security.access.hierarchicalroles.RoleHierarchy roleHierarchy() {
        return org.springframework.security.access.hierarchicalroles.RoleHierarchyImpl.fromHierarchy("OWNER > KITCHEN");
    }

    @Bean
    PasswordEncoder passwordEncoder() {
        return PasswordEncoderFactories.createDelegatingPasswordEncoder();
    }

    /** Course 10, unit 08 (also the password service): users from app_user (V8), read on every sign-in. */
    @Bean
    TiffinBoxUsers tiffinBoxUsers(com.tiffinbox.AppUserRepository users) {
        return new TiffinBoxUsers(users);
    }

    /** The table's UserDetailsService AND UserDetailsPasswordService: an outdated hash is re-stored at sign-in (DaoAuthenticationProvider). */
    static final class TiffinBoxUsers implements UserDetailsService, org.springframework.security.core.userdetails.UserDetailsPasswordService {
        private final com.tiffinbox.AppUserRepository users;
        TiffinBoxUsers(com.tiffinbox.AppUserRepository users) { this.users = users; }

        @Override
        public org.springframework.security.core.userdetails.UserDetails loadUserByUsername(String name) {
            return users.findById(name)
                    .filter(u -> u.getPasswordHash() != null)
                    .map(u -> User.withUsername(u.getUsername()).password(u.getPasswordHash()).authorities(u.getAuthority())
                            .disabled(!u.isEnabled()).build())
                    .orElseThrow(() -> new org.springframework.security.core.userdetails.UsernameNotFoundException("no such user, or no password set"));
        }

        @Override
        public org.springframework.security.core.userdetails.UserDetails updatePassword(org.springframework.security.core.userdetails.UserDetails user, String newHash) {
            users.findById(user.getUsername()).ifPresent(u -> { u.setPasswordHash(newHash); users.save(u); });
            return User.withUserDetails(user).password(newHash).build();
        }
    }

    /** Course 10, unit 08: a row with no hash gets one at start from the config tree (secrets/tiffinbox/users/<lower-case name>), if that file exists. */
    @Bean
    org.springframework.boot.ApplicationRunner passwordsFromConfigTree(com.tiffinbox.AppUserRepository users, PasswordEncoder encoder,
                                                                     org.springframework.core.env.Environment env) {
        return args -> users.findByPasswordHashIsNull().forEach(u -> {
            String pw = env.getProperty("tiffinbox.users." + u.getUsername().toLowerCase(java.util.Locale.ROOT));
            if (pw != null && !pw.isBlank()) { u.setPasswordHash(encoder.encode(pw.strip())); users.save(u); }
        });
    }
}
