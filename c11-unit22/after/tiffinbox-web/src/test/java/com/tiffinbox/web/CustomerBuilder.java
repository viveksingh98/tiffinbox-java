package com.tiffinbox.web;

import com.tiffinbox.Customer;
import java.util.UUID;

/**
 * Course 11, unit 22 (2026-12-15): a test-data builder for {@link Customer}. Every field has a valid default, and the name is one no
 * other test uses unless the test names one, so a test says only what matters to it: {@code aCustomer().mealsPerDay(2).build()}.
 *
 * <p>Why a reviewer keeps it: {@link CustomerFieldsTest} used to read the seed's four customers from the one in-memory database the
 * suite's contexts share, and went red when Surefire ran another class first that had added a customer who sorts before them. It now
 * makes its own rows with this builder and asks only about them. The database is still shared, and each context's cached list can
 * still be stale; this builder removes the fields test's dependence on other tests' rows, nothing more.
 *
 * <p>Test code only: a plain class with no Spring annotation, so no component scan registers it.
 */
final class CustomerBuilder {

    private String name = "zb-" + UUID.randomUUID().toString().substring(0, 8);
    private int mealsPerDay = 1;
    private int pricePerMeal = 100;
    private String mealType = "VEG";

    static CustomerBuilder aCustomer() {
        return new CustomerBuilder();
    }

    CustomerBuilder named(String name) { this.name = name; return this; }

    CustomerBuilder mealsPerDay(int mealsPerDay) { this.mealsPerDay = mealsPerDay; return this; }

    CustomerBuilder pricePerMeal(int pricePerMeal) { this.pricePerMeal = pricePerMeal; return this; }

    CustomerBuilder mealType(String mealType) { this.mealType = mealType; return this; }

    Customer build() {
        return new Customer(name, mealsPerDay, pricePerMeal, mealType);
    }
}
