import org.springframework.security.config.annotation.web.builders.HttpSecurity;
public class Gone2 { static void f(HttpSecurity http) throws Exception { http.csrf(c -> c.and()); } }
