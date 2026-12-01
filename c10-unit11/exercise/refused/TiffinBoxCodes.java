package com.tiffinbox.web;

import java.util.ArrayList;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.authentication.AccountStatusUserDetailsChecker;
import org.springframework.security.authentication.AuthenticationProvider;
import org.springframework.security.authentication.ott.InMemoryOneTimeTokenService;
import org.springframework.security.authentication.ott.InvalidOneTimeTokenException;
import org.springframework.security.authentication.ott.OneTimeToken;
import org.springframework.security.authentication.ott.OneTimeTokenAuthentication;
import org.springframework.security.authentication.ott.OneTimeTokenAuthenticationToken;
import org.springframework.security.authentication.ott.OneTimeTokenService;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.GrantedAuthority;
import org.springframework.security.core.authority.FactorGrantedAuthority;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.web.authentication.ott.OneTimeTokenGenerationSuccessHandler;

/** Course 10, unit 11: TiffinBox's one-time code - the code goes to TiffinBox's in-memory outbox (never an email, SMS or file); TiffinBox's
 * own provider consumes it and checks the account's status (Spring Security 7.1.3's provider does not). */
@Configuration(proxyBeanMethods = false)
class TiffinBoxCodes {

    @Bean
    OneTimeTokenService oneTimeCodes() { return new InMemoryOneTimeTokenService(); }

    /** BLUE C10-S2 (RED #84): the outbox is a map in memory, keyed by the name TiffinBox's own user store returns - no file, no name
     * taken from the request. A code for a name the store does not know is never delivered (and the answer is the same redirect). */
    static final class TiffinBoxOutbox {
        private final java.util.concurrent.ConcurrentHashMap<String, String> codes = new java.util.concurrent.ConcurrentHashMap<>();
        void put(String user, String code) { codes.put(user, code); }
        java.util.Optional<String> take(String user) { return java.util.Optional.ofNullable(codes.remove(user)); }
        int size() { return codes.size(); }
    }

    @Bean
    TiffinBoxOutbox tiffinBoxOutbox() { return new TiffinBoxOutbox(); }

    @Bean
    OneTimeTokenGenerationSuccessHandler toOutbox(TiffinBoxOutbox outbox, UserDetailsService users) {
        return (request, response, token) -> {
            try {
                UserDetails user = users.loadUserByUsername(token.getUsername());
                outbox.put(user.getUsername(), token.getTokenValue());
            } catch (org.springframework.security.core.userdetails.UsernameNotFoundException unknown) {
                // nothing delivered, nothing written; the same answer as for a known name (no enumeration)
            }
            response.sendRedirect("/login/ott");
        };
    }

    @Bean
    TiffinBoxCodeProvider codeProvider(OneTimeTokenService codes, UserDetailsService users) { return new TiffinBoxCodeProvider(codes, users); }

    static final class TiffinBoxCodeProvider implements AuthenticationProvider {
        private final OneTimeTokenService codes;
        private final UserDetailsService users;
        private final AccountStatusUserDetailsChecker status = new AccountStatusUserDetailsChecker();
        TiffinBoxCodeProvider(OneTimeTokenService codes, UserDetailsService users) { this.codes = codes; this.users = users; }

        @Override
        public Authentication authenticate(Authentication authentication) {
            OneTimeToken code = codes.consume((OneTimeTokenAuthenticationToken) authentication);
            if (code == null) throw new InvalidOneTimeTokenException("Invalid code");
            UserDetails user = users.loadUserByUsername(code.getUsername());
            status.check(user);
            var authorities = new ArrayList<GrantedAuthority>(user.getAuthorities());
            authorities.add(FactorGrantedAuthority.fromAuthority(FactorGrantedAuthority.OTT_AUTHORITY));
            return new OneTimeTokenAuthentication(user, authorities);
        }

        @Override
        public boolean supports(Class<?> type) { return OneTimeTokenAuthenticationToken.class.isAssignableFrom(type); }
    }
}
