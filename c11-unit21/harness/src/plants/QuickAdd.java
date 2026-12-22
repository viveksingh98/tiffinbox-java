package com.tiffinbox.web;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.MealType;

/** PLANT (unit 21, a scratch copy only): a web class that saves around CustomerRepository. No bean, nothing calls it. */
class QuickAdd {
    private final CustomerEntityRepository customers;
    QuickAdd(CustomerEntityRepository customers) { this.customers = customers; }
    void add(String name) {
        customers.save(new CustomerEntity(name, 1, 100, MealType.VEG));
    }
}
