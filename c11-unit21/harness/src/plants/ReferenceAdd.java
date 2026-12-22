package com.tiffinbox.web;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import java.util.List;

/** PLANT (unit 21, a scratch copy only): the write as a method reference, not a call. No bean, nothing calls it. */
class ReferenceAdd {
    private final CustomerEntityRepository customers;
    ReferenceAdd(CustomerEntityRepository customers) { this.customers = customers; }
    void addAll(List<CustomerEntity> all) {
        all.forEach(customers::save);
    }
}
