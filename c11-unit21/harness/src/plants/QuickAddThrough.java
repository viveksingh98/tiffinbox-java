package com.tiffinbox.web;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerRepository;
import java.sql.SQLException;

/** PLANT (unit 21, a scratch copy only): the same act through CustomerRepository.add. No bean, nothing calls it. */
class QuickAddThrough {
    private final CustomerRepository customers;
    QuickAddThrough(CustomerRepository customers) { this.customers = customers; }
    void add(String name) throws SQLException {
        customers.add(new Customer(name, 1, 100, "VEG"));
    }
}
