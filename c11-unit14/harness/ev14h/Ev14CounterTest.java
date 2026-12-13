package ev14h;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.ArrayList;
import java.util.List;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.MealType;
import com.tiffinbox.PauseEntity;
import jakarta.persistence.EntityManager;
import jakarta.persistence.EntityManagerFactory;
import org.hibernate.SessionFactory;
import org.hibernate.stat.Statistics;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import slice.DataSlice;

/** EV14 HARNESS (labelled, ev14h): E14-C on H2 - both counters, the entity graph vs findAll + getPauses (the planted N+1, red on purpose). */
@DataJpaTest(properties = "spring.jpa.properties.hibernate.generate_statistics=true")
@ContextConfiguration(classes = DataSlice.class)
class Ev14CounterTest {
    @Autowired CustomerEntityRepository customers;
    @Autowired EntityManager em;
    @Autowired EntityManagerFactory emf;
    @Autowired JdbcTemplate jdbc;

    static String db(JdbcTemplate jdbc) throws Exception {
        try (var c = jdbc.getDataSource().getConnection()) { return c.getMetaData().getDatabaseProductName() + " " + c.getMetaData().getDatabaseProductVersion(); }
    }

    static void seed(CustomerEntityRepository customers, EntityManager em) {
        List<CustomerEntity> added = new ArrayList<>();
        for (int i = 1; i <= 36; i++) added.add(new CustomerEntity("Customer %02d".formatted(i), 1 + i % 3, 100, MealType.values()[i % 3]));
        customers.saveAll(added);
        for (CustomerEntity c : added) em.persist(new PauseEntity(c, 2));
        em.flush(); em.clear();
    }

    static long[] count(String label, String db, Statistics stats, List<CustomerEntity> all) {
        int days = all.stream().mapToInt(c -> c.getPauses().stream().mapToInt(PauseEntity::getDays).sum()).sum();
        long p = stats.getPrepareStatementCount(), q = stats.getQueryExecutionCount();
        System.out.println("EV14C " + label + " · database " + db + " · customers " + all.size() + " · pause days " + days + " · prepareStatementCount " + p + " · queryExecutionCount " + q);
        return new long[] {p, q};
    }

    @Test
    void c1EntityGraphGreen() throws Exception {
        String db = db(jdbc); assertThat(db).startsWith("H2 ");
        seed(customers, em);
        var stats = emf.unwrap(SessionFactory.class).getStatistics(); stats.clear();
        long[] n = count("c1 findAllByOrderByNameAsc (entity graph)", db, stats, customers.findAllByOrderByNameAsc());
        assertThat(n[0]).isEqualTo(1L);
    }

    @Test
    void c2PlantedNPlusOneRed() throws Exception {
        String db = db(jdbc); assertThat(db).startsWith("H2 ");
        seed(customers, em);
        var stats = emf.unwrap(SessionFactory.class).getStatistics(); stats.clear();
        long[] n = count("c2 findAll + getPauses (no graph, the PLANT)", db, stats, customers.findAll());
        assertThat(n[0]).isEqualTo(1L);
    }
}
