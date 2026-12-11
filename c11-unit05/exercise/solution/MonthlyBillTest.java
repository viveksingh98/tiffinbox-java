package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

import com.tiffinbox.Customer;

/**
 * Course 11, unit 05 - the exercise's SOLUTION (a LABELLED harness test, never in the anchor): monthlyBill() is a method of a record; no
 * bean takes part in it. The annotation is gone and the same assertion runs as plain JUnit: no Spring test context is started.
 */
class MonthlyBillTest {

    @Test
    void ravisMonthlyBillIsTwoMealsAt120ForThirtyDays() {
        assertThat(new Customer("Ravi", 2, 120, "VEG").monthlyBill()).isEqualTo(7200);
    }
}
