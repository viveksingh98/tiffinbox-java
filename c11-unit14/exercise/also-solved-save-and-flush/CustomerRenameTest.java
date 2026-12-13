package ev14x;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import org.springframework.dao.DataIntegrityViolationException;
import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import jakarta.persistence.EntityManager;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.test.context.ContextConfiguration;
import slice.DataSlice;

/** Course 11, unit 14 exercise: "This test renames Ravi to Meera and passes. Make it catch the taken name." Meera is already a customer
 *  (Flyway's seed); customer names are unique. The check runs this class twice: as written (Meera, taken) and with -Dev14x.to=Nobody (free). */
@DataJpaTest
@ContextConfiguration(classes = DataSlice.class)
class CustomerRenameTest {
    static final String TO = System.getProperty("ev14x.to", "Meera");
    @Autowired CustomerEntityRepository customers;
    @Autowired EntityManager em;

    @Test
    void renameRaviToATakenName() {
        CustomerEntity ravi = customers.findByName("Ravi").orElseThrow();
        ravi.change(TO, ravi.getMealsPerDay(), ravi.getPricePerMeal(), ravi.getMealType());
        assertThatThrownBy(() -> customers.saveAndFlush(ravi)).isInstanceOf(DataIntegrityViolationException.class);
    }
}
