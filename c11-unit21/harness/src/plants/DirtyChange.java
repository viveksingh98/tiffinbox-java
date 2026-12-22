package com.tiffinbox.web;

import com.tiffinbox.CustomerEntityRepository;

/** PLANT (unit 21, a scratch copy only): no write method at all: an entity read here and changed; inside a transaction Hibernate writes it. No bean, nothing calls it. */
class DirtyChange {
    private final CustomerEntityRepository customers;
    DirtyChange(CustomerEntityRepository customers) { this.customers = customers; }
    void oneMore(String name) {
        customers.findByName(name).ifPresent(c -> c.setMealsPerDay(c.getMealsPerDay() + 1));
    }
}
