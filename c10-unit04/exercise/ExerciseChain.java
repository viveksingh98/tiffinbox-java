package c10ex;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.web.SecurityFilterChain;

/** Course 10, unit 04 - the exercise's chain. As shipped: the old style - authorizeRequests is gone from Spring Security 7, so javac stops here. */
@Configuration(proxyBeanMethods = false)
public class ExerciseChain {

    @Bean
    SecurityFilterChain chain(HttpSecurity http) throws Exception {
        http.authorizeRequests(a -> a.anyRequest().authenticated())
            .httpBasic(Customizer.withDefaults());
        return http.build();
    }
}
