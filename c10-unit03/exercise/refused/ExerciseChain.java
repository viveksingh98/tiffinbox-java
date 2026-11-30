package c10ex;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.SecurityFilterChain;

/** Unit 03's exercise — a plausible WRONG solution, refused by the check by name: one filter fewer, but the wrong one (CSRF switched off, CORS still on). */
@Configuration(proxyBeanMethods = false)
public class ExerciseChain {

    @Bean
    SecurityFilterChain chain(HttpSecurity http) throws Exception {
        http.authorizeHttpRequests(a -> a.anyRequest().authenticated());
        http.formLogin(Customizer.withDefaults()).httpBasic(Customizer.withDefaults());
        http.csrf(c -> c.disable());
        return http.build();
    }
}
