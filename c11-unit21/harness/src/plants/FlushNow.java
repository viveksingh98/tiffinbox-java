package com.tiffinbox.web;

import com.tiffinbox.CustomerEntityRepository;

/** PLANT (unit 21, a scratch copy only): a write method whose name starts with neither save nor delete. No bean, nothing calls it. */
class FlushNow {
    private final CustomerEntityRepository customers;
    FlushNow(CustomerEntityRepository customers) { this.customers = customers; }
    void now() {
        customers.flush();
    }
}
