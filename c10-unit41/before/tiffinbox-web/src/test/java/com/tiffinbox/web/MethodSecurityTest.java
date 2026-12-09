package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerRepository;
import java.util.List;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.AuthorityUtils;
import org.springframework.security.core.context.SecurityContextHolder;

/**
 * Course 10, unit 31: method security is on ({@code @EnableMethodSecurity} on {@link TiffinBoxSecurity}) and
 * {@link CustomerDirectory#visibleCustomers()} carries one {@code @PostFilter}. Ravi (CUSTOMER) gets his own row only, Asha (OWNER) every
 * row - and the repository's cached list keeps every row after Ravi's call, because the method filters a copy. (Other tests in this
 * context add customers, so the lists are compared with the repository's, not with a fixed count.) Without the annotation, or
 * without {@code @EnableMethodSecurity}, Ravi's assertion turns red (he gets every row); with the method returning the cached list itself, the
 * cached list's assertion turns red (it is cut down to Ravi).
 */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class MethodSecurityTest {

    @Autowired
    CustomerDirectory directory;

    @Autowired
    CustomerRepository customers;

    private static void signIn(String name, String authority) {
        SecurityContextHolder.getContext().setAuthentication(
                UsernamePasswordAuthenticationToken.authenticated(name, null, AuthorityUtils.createAuthorityList(authority)));
    }

    private static List<String> names(List<Customer> list) {
        return list.stream().map(Customer::name).toList();
    }

    @AfterEach
    void signOut() {
        SecurityContextHolder.clearContext();
    }

    @Test
    void raviSeesOnlyHimself() throws Exception {
        signIn("Ravi", "CUSTOMER");
        assertThat(names(directory.visibleCustomers())).as("Ravi's visible customers").containsExactly("Ravi");
    }

    @Test
    void ashaSeesEveryCustomer() throws Exception {
        signIn("Asha", "OWNER");
        List<String> all = names(customers.findAll());
        assertThat(all).as("the repository's list").contains("Meera", "Priya", "Ravi", "Sunil");
        assertThat(names(directory.visibleCustomers())).as("Asha's visible customers").isEqualTo(all);
    }

    @Test
    void theCachedListKeepsEveryCustomerAfterRavisCall() throws Exception {
        List<String> before = names(customers.findAll());
        signIn("Ravi", "CUSTOMER");
        directory.visibleCustomers();
        assertThat(names(customers.findAll())).as("the repository's cached list after Ravi's call").isEqualTo(before).contains("Meera", "Priya", "Sunil");
    }
}
