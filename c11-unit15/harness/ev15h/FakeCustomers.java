package ev15h;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;

import java.lang.reflect.Proxy;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

import org.springframework.dao.DataIntegrityViolationException;

/**
 * Course 11 unit 15 (HARNESS, package ev15h, outside com.tiffinbox - S11.39): the hand-written fake of CustomerEntityRepository, the
 * probe's (probe3.S3pMockFakeTest.fake()) moved into a class of its own so its divergences can be printed by a test (S11.43).
 * A list behind the three methods CustomerRepository calls (save, findAll, findByName). DIVERGENCES from the real table, by
 * construction: findAll(Sort) ignores the Sort (rows in insertion order); save keeps the one rule the real table keeps (a unique
 * name: a second save of a taken name throws DataIntegrityViolationException with SQLState 23505); every other method refuses
 * (UnsupportedOperationException "fake: <method>").
 */
public final class FakeCustomers {

    private FakeCustomers() {
    }

    public static CustomerEntityRepository create() {
        List<CustomerEntity> rows = new ArrayList<>();
        return (CustomerEntityRepository) Proxy.newProxyInstance(FakeCustomers.class.getClassLoader(),
                new Class<?>[] {CustomerEntityRepository.class}, (p, m, a) -> switch (m.getName()) {
                    case "save" -> {
                        var e = (CustomerEntity) a[0];
                        if (rows.stream().anyMatch(r -> r.getName().equals(e.getName()))) {
                            throw new DataIntegrityViolationException("fake: name taken", new SQLException("fake: name taken", "23505"));
                        }
                        rows.add(e);
                        yield e;
                    }
                    case "findAll" -> List.copyOf(rows);
                    case "findByName" -> rows.stream().filter(r -> r.getName().equals(a[0])).findFirst();
                    case "toString" -> "FakeCustomers" + rows.size();
                    case "hashCode" -> System.identityHashCode(p);
                    case "equals" -> p == a[0];
                    default -> throw new UnsupportedOperationException("fake: " + m.getName());
                });
    }
}
