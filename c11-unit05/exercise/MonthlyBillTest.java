package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

import com.tiffinbox.Customer;

/**
 * Course 11, unit 05 - the exercise, shipped BROKEN (a LABELLED harness test, never in the anchor): the question is plain arithmetic -
 * is Ravi's monthly bill two meals a day at 120, thirty days? - and it rides the whole application: @TiffinBoxSpringTest starts the full
 * MOCK context for one multiplication. Which layer answers this question? Move this test down a layer, keeping the assertion.
 */
@TiffinBoxSpringTest
class MonthlyBillTest {

    @Test
    void ravisMonthlyBillIsTwoMealsAt120ForThirtyDays() {
        assertThat(new Customer("Ravi", 2, 120, "VEG").monthlyBill()).isEqualTo(7200);
    }
}
