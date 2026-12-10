package com.tiffinbox.web;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerRepository;
import org.springframework.security.access.prepost.PostFilter;
import org.springframework.stereotype.Service;

import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/**
 * Course 10, unit 31: TiffinBox's first method-security check - one {@code @PostFilter} on one method of a service that is NOT final
 * (method security wraps the bean in a proxy subclass; twelve of TiffinBox's controllers are {@code final}, so none of them carries an
 * annotation - one would stop the start). {@code @EnableMethodSecurity} is on {@link TiffinBoxSecurity}.
 *
 * <p>The filter keeps the customers the caller may see: their own row, or every row for the owner. It works on the list the method
 * returns, removing elements from it - so the method returns a COPY. The repository's {@code findAll()} is {@code @Cacheable("customers")}:
 * on the default run its list is the cached object itself, shared by every caller (Asha's dashboard included), and filtering it would
 * cut that shared list down to the caller (../c10-unit31, the hook's capture).
 */
@Service
public class CustomerDirectory {

    private final CustomerRepository customers;

    public CustomerDirectory(CustomerRepository customers) {
        this.customers = customers;
    }

    @PostFilter("filterObject.name() == authentication.name or hasAuthority('OWNER')")
    public List<Customer> visibleCustomers() throws SQLException {
        return new ArrayList<>(customers.findAll());
    }
}
