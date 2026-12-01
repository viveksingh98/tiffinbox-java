package c10probe;

import jakarta.servlet.DispatcherType;
import java.nio.file.Files;
import java.nio.file.Path;
import org.springframework.boot.security.autoconfigure.web.servlet.PathRequest;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.factory.PasswordEncoderFactories;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.access.expression.WebExpressionAuthorizationManager;

/** C10 S1 probe — U04's probe chain (a labelled probe change, never the anchor): one SecurityFilterChain bean, two users as the data names them. */
@Configuration(proxyBeanMethods = false)
public class U04Chain {

    @Bean
    SecurityFilterChain probeChain(HttpSecurity http, Environment env) throws Exception {
        boolean errorPermit = env.getProperty("c10.error-permit", Boolean.class, false);
        boolean cors = env.getProperty("c10.cors", Boolean.class, false);
        boolean shutdownCsrfIgnored = env.getProperty("c10.shutdown-csrf-ignored", Boolean.class, false);   // ⚑3 (A): the loser's evidence only
        http.authorizeHttpRequests(a -> {
            if (errorPermit) {
                a.dispatcherTypeMatchers(DispatcherType.ERROR).permitAll();
            }
            a.requestMatchers("/actuator/health", "/actuator/health/**", "/login").permitAll()
             .requestMatchers(PathRequest.toStaticResources().atCommonLocations()).permitAll()
             .requestMatchers(HttpMethod.POST, "/shutdown").hasAuthority("OWNER")
             .requestMatchers("/revenue", "/kitchen", "/dashboard", "/actuator/**").hasAuthority("OWNER")
             .requestMatchers("/customers/new", "/customers/feed", "/customers/import").authenticated()
             .requestMatchers(HttpMethod.GET, "/customers/{name}").access(new WebExpressionAuthorizationManager("#name == authentication.name"))
             .anyRequest().authenticated();
        });
        http.formLogin(Customizer.withDefaults()).httpBasic(Customizer.withDefaults());
        if (cors) {
            http.cors(Customizer.withDefaults());
        } else {
            http.cors(c -> c.disable());
        }
        if (shutdownCsrfIgnored) {
            http.csrf(c -> c.ignoringRequestMatchers(org.springframework.security.web.servlet.util.matcher.PathPatternRequestMatcher.withDefaults().matcher(HttpMethod.POST, "/shutdown")));
        }
        return http.build();
    }

    @Bean
    UserDetailsService probeUsers(Environment env) throws Exception {
        Path dir = Path.of(env.getRequiredProperty("c10.pwdir"));
        PasswordEncoder enc = PasswordEncoderFactories.createDelegatingPasswordEncoder();
        return new InMemoryUserDetailsManager(
            User.withUsername("Asha").password(enc.encode(Files.readString(dir.resolve("asha")).strip())).authorities("OWNER").build(),
            User.withUsername("Ravi").password(enc.encode(Files.readString(dir.resolve("ravi")).strip())).authorities("CUSTOMER").build());
    }
}
