package ev14h;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.CustomerEntityRepository;
import jakarta.persistence.EntityManager;
import jakarta.persistence.EntityManagerFactory;
import org.hibernate.SessionFactory;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.testcontainers.context.ImportTestcontainers;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import slice.DataSlice;
import slice.SharedPostgres;

/** EV14 HARNESS (labelled, ev14h): E14-C on PostgreSQL (the anchor's digest = local postgres:18-alpine; no pull) - both counters, green and the planted red. */
@DataJpaTest(properties = "spring.jpa.properties.hibernate.generate_statistics=true")
@ContextConfiguration(classes = DataSlice.class)
@ImportTestcontainers(SharedPostgres.class)
class Ev14PgTest {
    @Autowired CustomerEntityRepository customers;
    @Autowired EntityManager em;
    @Autowired EntityManagerFactory emf;
    @Autowired JdbcTemplate jdbc;

    @Test
    void p1EntityGraphGreen() throws Exception {
        System.out.println("EV14PG session " + org.testcontainers.DockerClientFactory.SESSION_ID);
        String db = Ev14CounterTest.db(jdbc); assertThat(db).startsWith("PostgreSQL ");
        Ev14CounterTest.seed(customers, em);
        var stats = emf.unwrap(SessionFactory.class).getStatistics(); stats.clear();
        long[] n = Ev14CounterTest.count("p1 findAllByOrderByNameAsc (entity graph)", db, stats, customers.findAllByOrderByNameAsc());
        assertThat(n[0]).isEqualTo(1L);
    }

    @Test
    void p2PlantedNPlusOneRed() throws Exception {
        System.out.println("EV14PG session " + org.testcontainers.DockerClientFactory.SESSION_ID);
        String db = Ev14CounterTest.db(jdbc); assertThat(db).startsWith("PostgreSQL ");
        Ev14CounterTest.seed(customers, em);
        var stats = emf.unwrap(SessionFactory.class).getStatistics(); stats.clear();
        long[] n = Ev14CounterTest.count("p2 findAll + getPauses (no graph, the PLANT)", db, stats, customers.findAll());
        assertThat(n[0]).isEqualTo(1L);
    }
}
