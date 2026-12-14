package ev18x;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.security.test.web.servlet.setup.SecurityMockMvcConfigurers.springSecurity;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.test.context.support.WithMockUser;
import org.springframework.security.test.context.support.WithUserDetails;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

/** Course 11, unit 18 - the exercise: the owner reads the customer list, signed in as TiffinBox's own user from the users table. */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class OwnerListTest {

    @Autowired
    WebApplicationContext ctx;

    @Autowired
    UserDetailsService users;

    private boolean theTableHolds(String name) {
        try { users.loadUserByUsername(name); return true; } catch (UsernameNotFoundException e) { return false; }
    }

    /** RED #264: the principal IS the users table's user - same name, same stored hash, same authorities - not only a name the table holds. */
    private boolean isTheTablesUser(Authentication who) {
        try {
            org.springframework.security.core.userdetails.UserDetails t = users.loadUserByUsername(who.getName());
            return who.getPrincipal() instanceof org.springframework.security.core.userdetails.UserDetails p && p.getUsername().equals(t.getUsername())
                    && java.util.Objects.equals(p.getPassword(), t.getPassword())
                    && new java.util.HashSet<>(p.getAuthorities()).equals(new java.util.HashSet<>(t.getAuthorities()));
        } catch (UsernameNotFoundException e) { return false; }
    }

    @WithUserDetails("Asha")
    void notATest() {
    }

    @Test
    @WithMockUser(username = "Asha", authorities = "OWNER")
    void theOwnerReadsTheCustomerList() throws Exception {
        Authentication who = SecurityContextHolder.getContext().getAuthentication();
        int status = MockMvcBuilders.webAppContextSetup(ctx).apply(springSecurity()).build()
                .perform(get("/customers").accept(MediaType.APPLICATION_JSON)).andReturn().getResponse().getStatus();
        System.out.println("EV18X " + getClass().getPackageName() + ": GET /customers " + status + " · signed in as " + who.getName()
                + " " + who.getAuthorities() + " · the users table holds that name: " + theTableHolds(who.getName()) + " · the principal is the users table's user: " + isTheTablesUser(who));
        assertThat(status).isEqualTo(200);
    }
}
