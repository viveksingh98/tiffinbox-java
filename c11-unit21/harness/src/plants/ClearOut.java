package com.tiffinbox.web;

import com.tiffinbox.CustomerEntityRepository;

/** PLANT (unit 21, a scratch copy only): an inherited write whose name does not start with save. No bean, nothing calls it. */
class ClearOut {
    private final CustomerEntityRepository customers;
    ClearOut(CustomerEntityRepository customers) { this.customers = customers; }
    void all() {
        customers.deleteAllInBatch();
    }
}
