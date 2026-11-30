package c10ex;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.SecurityFilterChain;

/** Unit 03's exercise — the solution: the default chain's form login and Basic, declared, with CORS switched off (U04's probe chain does the same). */
@Configuration(proxyBeanMethods = false)
public class ExerciseChain {

    @Bean
    SecurityFilterChain chain(HttpSecurity http) throws Exception {
        http.authorizeHttpRequests(a -> a.anyRequest().authenticated());
        http.formLogin(Customizer.withDefaults()).httpBasic(Customizer.withDefaults());
        http.cors(c -> c.disable());
        return http.build();
    }
}
