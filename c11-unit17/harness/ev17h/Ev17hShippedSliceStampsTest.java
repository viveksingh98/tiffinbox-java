package ev17h;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.MealType;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.test.context.ContextConfiguration;
import slice.DataSlice;

/** EV17 harness (scratch only): E17-C the shipped slice (DataSlice, the system clock) - two rows' stamps as printed. */
@DataJpaTest
@ContextConfiguration(classes = DataSlice.class)
class Ev17hShippedSliceStampsTest {
    @Autowired CustomerEntityRepository customers;
    @Test void stamps() {
        CustomerEntity a = customers.saveAndFlush(new CustomerEntity("Clock Asha", 1, 100, MealType.VEG));
        CustomerEntity b = customers.saveAndFlush(new CustomerEntity("Clock Bina", 1, 100, MealType.VEG));
        System.out.println("EVSTAMPS the shipped slice: first row createdAt " + a.getCreatedAt() + " · second row createdAt " + b.getCreatedAt());
        System.out.println("EVSTAMPS the shipped slice: the two rows' createdAt " + (a.getCreatedAt().equals(b.getCreatedAt()) ? "EQUAL" : "DIFFERENT")
                + " · first row createdAt = updatedAt " + a.getCreatedAt().equals(a.getUpdatedAt()));
    }
}
