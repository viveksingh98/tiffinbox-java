package com.tiffinbox;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.test.context.ContextConfiguration;

import slice.FixedClockDataSlice;

/**
 * Course 11, unit 17 (2026-12-14): the auditing stamps under a fixed clock.
 *
 * <p>CustomerEntity's {@code createdAt} and {@code updatedAt} are filled by Spring Data's auditing listener from the clock it is
 * given. On the shipped data slice that is the system clock, so a test can only say the stamps are "recent". On
 * {@link FixedClockDataSlice} the clock is a {@code DateTimeProvider} bean that always answers one fixed date and time: two customers saved
 * here get exactly that value in all four stamps, and the test asserts it. The slice test's transaction rolls both rows back.
 */
@DataJpaTest
@ContextConfiguration(classes = FixedClockDataSlice.class)
class FixedClockStampsTest {

    @Autowired
    CustomerEntityRepository customers;

    @Test
    void everyStampIsTheFixedValue() {
        CustomerEntity first = customers.saveAndFlush(new CustomerEntity("Clock Asha", 1, 100, MealType.VEG));
        CustomerEntity second = customers.saveAndFlush(new CustomerEntity("Clock Bina", 1, 100, MealType.VEG));
        System.out.println("U17 STAMPS the fixed-clock slice: first row createdAt " + first.getCreatedAt() + " · updatedAt "
                + first.getUpdatedAt() + " · second row createdAt " + second.getCreatedAt() + " · updatedAt " + second.getUpdatedAt());
        assertThat(java.util.List.of(first.getCreatedAt(), first.getUpdatedAt(), second.getCreatedAt(), second.getUpdatedAt()))
                .containsOnly(FixedClockDataSlice.FIXED);
    }
}
