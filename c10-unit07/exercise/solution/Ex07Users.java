package c10u07ex;

import org.springframework.security.authentication.dao.DaoAuthenticationProvider;
import org.springframework.security.crypto.factory.PasswordEncoderFactories;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;

/** Unit 07's exercise (the course's harness, never TiffinBox's). The harness's user is stored as {noop}. Make one sign-in store it as bcrypt, cost ten. */
public class Ex07Users {
    public static DaoAuthenticationProvider provider(InMemoryUserDetailsManager users) {
        DaoAuthenticationProvider p = new DaoAuthenticationProvider(users);
        p.setPasswordEncoder(PasswordEncoderFactories.createDelegatingPasswordEncoder());
        p.setUserDetailsPasswordService(users);   // the solution: the manager is the password service, so an outdated stored form is re-encoded at sign-in
        return p;
    }
}
