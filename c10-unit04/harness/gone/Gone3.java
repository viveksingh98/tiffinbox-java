import org.springframework.security.config.annotation.web.builders.HttpSecurity;
public class Gone3 { static void f(HttpSecurity http) throws Exception { http.authorizeRequests(a -> a.anyRequest().authenticated()); } }
