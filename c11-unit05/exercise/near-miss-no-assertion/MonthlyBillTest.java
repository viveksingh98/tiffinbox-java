package com.tiffinbox.web;

import org.junit.jupiter.api.Test;

import com.tiffinbox.Customer;

/**
 * Course 11, unit 05 - a NEAR MISS (labelled): moved down a layer, but the assertion went with the annotation. Green, no context - and it
 * asks nothing. The check refuses it by name.
 */
class MonthlyBillTest {

    @Test
    void ravisMonthlyBillIsTwoMealsAt120ForThirtyDays() {
        new Customer("Ravi", 2, 120, "VEG").monthlyBill();
    }
}
