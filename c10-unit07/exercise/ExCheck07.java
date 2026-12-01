package c10u07ex;

import java.nio.file.Files;
import java.nio.file.Path;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;

/** Unit 07's exercise driver (not the student's file): the harness's user asha stored as {noop}<the run's password>; ONE sign-in through
 *  Ex07Users.provider(users); prints the sign-in's outcome and the stored form's SHAPE after it (never a hash, never the password). */
public class ExCheck07 {
    public static void main(String[] a) throws Exception {
        String pw = Files.readString(Path.of(a[0])).strip();
        InMemoryUserDetailsManager users = new InMemoryUserDetailsManager(User.withUsername("asha").password("{noop}" + pw).authorities("OWNER").build());
        String outcome;
        try { Ex07Users.provider(users).authenticate(UsernamePasswordAuthenticationToken.unauthenticated("asha", pw)); outcome = "signed in"; }
        catch (Exception e) { outcome = "REFUSED " + e.getClass().getSimpleName() + ": " + e.getMessage(); }
        String s = users.loadUserByUsername("asha").getPassword();
        String shape = s.startsWith("{noop}") ? "{noop}<the password itself>" : s.replaceAll("^(\\{bcrypt\\}\\$2a\\$\\d\\d\\$)[./A-Za-z0-9]{53}$", "$1<53>");
        System.out.println("sign-in: " + outcome);
        System.out.println("stored after one sign-in: " + shape);
    }
}
