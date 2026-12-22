package com.tiffinbox.web;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.MealType;
import org.springframework.data.repository.CrudRepository;

/** PLANT (unit 21, a scratch copy only): the same save through a variable of the wider type CrudRepository. No bean, nothing calls it. */
class WiderTypeAdd {
    private final CrudRepository<CustomerEntity, Long> customers;
    WiderTypeAdd(CustomerEntityRepository customers) { this.customers = customers; }
    void add(String name) {
        customers.save(new CustomerEntity(name, 1, 100, MealType.VEG));
    }
}
