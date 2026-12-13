package ev15h;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.MealType;

import java.lang.reflect.Method;
import java.sql.SQLException;
import java.util.Arrays;
import java.util.stream.Collectors;

import org.junit.jupiter.api.Test;
import org.springframework.data.domain.Sort;

/**
 * Course 11 unit 15 (HARNESS, package ev15h): the fake's divergence list, printed by the harness itself (S11.43) - each divergence
 * DONE to the fake and its answer printed, never typed: findAll(Sort) ignores the Sort; save keeps the unique name; every other
 * method refuses (three called, each one's exception printed). Not one of the table's 9 tests; it never fails on purpose.
 */
class FakeDivergencesTest {

    @Test
    void divergences() {
        var fake = FakeCustomers.create();
        fake.save(new CustomerEntity("Ravi", 2, 120, MealType.VEG));
        fake.save(new CustomerEntity("Meera", 1, 100, MealType.VEG));
        System.out.println("EV15 FAKE D1 ignores Sort: saved Ravi then Meera; findAll(Sort.by(\"name\")) answered "
                + fake.findAll(Sort.by("name")).stream().map(CustomerEntity::getName).toList() + " (the real query orders by name)");
        try {
            fake.save(new CustomerEntity("Ravi", 1, 100, MealType.VEG));
            System.out.println("EV15 FAKE D2 keeps the unique name: NO - a second Ravi was stored");
        } catch (RuntimeException e) {
            System.out.println("EV15 FAKE D2 keeps the unique name: a second save of Ravi threw " + e.getClass().getSimpleName()
                    + " · SQLState " + (e.getCause() instanceof SQLException s ? s.getSQLState() : "(none)"));
        }
        for (String call : new String[] {"count", "findById", "deleteAll"}) {
            try {
                switch (call) {
                    case "count" -> fake.count();
                    case "findById" -> fake.findById(1L);
                    default -> fake.deleteAll();
                }
                System.out.println("EV15 FAKE D3 refuses " + call + "(): NO - it answered");
            } catch (RuntimeException e) {
                System.out.println("EV15 FAKE D3 refuses " + call + "(): " + e.getClass().getName() + ": " + e.getMessage());
            }
        }
        long methods = Arrays.stream(CustomerEntityRepository.class.getMethods()).filter(m -> !m.isDefault()).map(Method::getName).distinct().count();
        System.out.println("EV15 FAKE D4 answers 3 method names (save, findAll, findByName) of " + methods
                + " distinct abstract method names on CustomerEntityRepository; the rest refuse");
    }
}
