package com.tiffinbox.web;
// Course 10, unit 05 - the exercise. A PLAUSIBLE WRONG SOLUTION (S10.35): permitAll() - Asha gets 200, and so do Ravi and everyone else. Refused by name.

import jakarta.servlet.DispatcherType;
import org.springframework.beans.factory.annotation.Value;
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
import org.springframework.security.provisioning.InMemoryUserDetailsManager;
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
 * <p>The two users' passwords come from the config tree application.yaml imports - {@code secrets/tiffinbox/users/asha} and
 * {@code .../ravi}, one file each, never in a YAML file, never committed - and are stored encoded ({@code {bcrypt}}).
 */
@Configuration(proxyBeanMethods = false)
class TiffinBoxSecurity {

    @Bean
    SecurityFilterChain tiffinBoxChain(HttpSecurity http) throws Exception {
        http.authorizeHttpRequests(a -> a
                .dispatcherTypeMatchers(DispatcherType.ERROR).permitAll()
                .requestMatchers("/actuator/health", "/actuator/health/**", "/login").permitAll()
                .requestMatchers(PathRequest.toStaticResources().atCommonLocations()).permitAll()
                .requestMatchers(HttpMethod.POST, "/shutdown").hasAuthority("OWNER")
                .requestMatchers("/kitchen", "/dashboard", "/actuator/**").hasAuthority("OWNER")
                .requestMatchers("/revenue").permitAll()
                .anyRequest().authenticated())
            .formLogin(Customizer.withDefaults())
            .httpBasic(Customizer.withDefaults());
        return http.build();
    }

    @Bean
    UserDetailsService tiffinBoxUsers(@Value("${tiffinbox.users.asha}") String asha, @Value("${tiffinbox.users.ravi}") String ravi) {
        PasswordEncoder encoder = PasswordEncoderFactories.createDelegatingPasswordEncoder();
        return new InMemoryUserDetailsManager(
                User.withUsername("Asha").password(encoder.encode(asha.strip())).authorities("OWNER").build(),
                User.withUsername("Ravi").password(encoder.encode(ravi.strip())).authorities("CUSTOMER").build());
    }
}
