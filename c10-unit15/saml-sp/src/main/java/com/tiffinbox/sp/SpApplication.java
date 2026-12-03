package com.tiffinbox.sp;

import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;
import org.springframework.security.authentication.ProviderManager;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.Authentication;
import org.springframework.security.saml2.core.Saml2Error;
import org.springframework.security.saml2.core.Saml2ErrorCodes;
import org.springframework.security.saml2.core.Saml2ResponseValidatorResult;
import org.springframework.security.saml2.provider.service.authentication.OpenSaml5AuthenticationProvider;
import org.springframework.security.saml2.provider.service.authentication.Saml2AuthenticatedPrincipal;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

/**
 * A small separate SAML 2.0 service provider that stands in for TiffinBox's SAML side (Course 10 unit 15).
 * Everything needs a SAML sign-in; the SP's metadata is published. With {@code sp.require-in-response-to=true}
 * (the remedy, off by default) a response that answers no request is refused.
 */
@SpringBootApplication
@RestController
public class SpApplication {

    public static void main(String[] args) { SpringApplication.run(SpApplication.class, args); }

    @Bean
    SecurityFilterChain saml(HttpSecurity http, @Value("${sp.require-in-response-to}") boolean requireInResponseTo) throws Exception {
        http.authorizeHttpRequests(a -> a.anyRequest().authenticated());
        if (requireInResponseTo) {
            OpenSaml5AuthenticationProvider provider = new OpenSaml5AuthenticationProvider();
            provider.setResponseValidator(OpenSaml5AuthenticationProvider.ResponseValidator.withDefaults(token ->
                    token.getResponse().getInResponseTo() == null
                            ? Saml2ResponseValidatorResult.failure(new Saml2Error(Saml2ErrorCodes.INVALID_IN_RESPONSE_TO,
                                    "unsolicited response refused: no InResponseTo"))
                            : Saml2ResponseValidatorResult.success()));
            http.saml2Login(s -> s.authenticationManager(new ProviderManager(provider)));
        } else {
            http.saml2Login(Customizer.withDefaults());
        }
        http.saml2Metadata(Customizer.withDefaults());
        return http.build();
    }

    /** Who signed in — names and counts only (the shape a capture may show). */
    @GetMapping("/")
    String me(Authentication auth) {
        String authorities = auth.getAuthorities().stream().map(Object::toString).sorted().collect(Collectors.joining(","));
        StringBuilder sb = new StringBuilder();
        sb.append("authentication=").append(auth.getClass().getSimpleName()).append('\n');
        sb.append("name=").append(auth.getName()).append('\n');
        sb.append("authorities=").append(authorities).append('\n');
        if (auth.getPrincipal() instanceof Saml2AuthenticatedPrincipal p) {
            sb.append("principal=").append(p.getClass().getSimpleName()).append('\n');
            sb.append("relyingParty=").append(p.getRelyingPartyRegistrationId()).append('\n');
            sb.append("attributes=").append(p.getAttributes().keySet().stream().sorted().collect(Collectors.joining(","))).append('\n');
            sb.append("sessionIndexes=").append(p.getSessionIndexes().size()).append('\n');
        }
        return sb.toString();
    }
}
