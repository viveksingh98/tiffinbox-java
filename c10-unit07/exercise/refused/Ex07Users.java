package c10u07ex;

import org.springframework.security.authentication.dao.DaoAuthenticationProvider;
import org.springframework.security.crypto.password.NoOpPasswordEncoder;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;

/** Unit 07's exercise (the course's harness, never TiffinBox's). The harness's user is stored as {noop}. Make one sign-in store it as bcrypt, cost ten. */
public class Ex07Users {
    @SuppressWarnings("deprecation")
    public static DaoAuthenticationProvider provider(InMemoryUserDetailsManager users) {
        DaoAuthenticationProvider p = new DaoAuthenticationProvider(users);
        p.setPasswordEncoder(NoOpPasswordEncoder.getInstance());   // the WRONG solution, refused by name: it compares the typed password with "{noop}..."
        p.setUserDetailsPasswordService(users);
        return p;
    }
}
