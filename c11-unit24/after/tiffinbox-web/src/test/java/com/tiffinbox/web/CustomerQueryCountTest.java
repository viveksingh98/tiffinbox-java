package com.tiffinbox.web;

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
import org.springframework.transaction.annotation.Transactional;

/**
 * Course 11, unit 14 (2026-12-13): the N+1 guard that runs at package. Course 7's statement counter
 * (CustomerEntityRepositoryIT) runs only in the container execution, so a build without Docker never asked it; this class asks
 * the same question in Surefire's default execution, on H2. It seeds 36 customers with a pause each inside the test's own
 * transaction (Spring rolls it back after the test, so the shared database is left as found), switches Hibernate's statistics on
 * for this test only, reads every customer with her pauses through findAllByOrderByNameAsc, and asserts ONE prepared statement:
 * the entity graph joins the pauses in. Take the graph away and the count is one per customer plus one - the test goes red.
 * The counter is Hibernate's prepareStatementCount (statements prepared), not queryExecutionCount (queries run): they differ.
 * It carries TiffinBoxSpringTest's attributes and @Transactional only - @Transactional is not part of a context's key - so it shares
 * the suite's full context and adds none. The statistics switch is put back as found, and that is asserted too.
 */
@TiffinBoxSpringTest
@Transactional
class CustomerQueryCountTest {

    @Autowired CustomerEntityRepository customers;
    @Autowired EntityManager em;
    @Autowired EntityManagerFactory emf;

    @Test
    void everyCustomerAndHerPausesInOneStatement() {
        List<CustomerEntity> added = new ArrayList<>();
        for (int i = 1; i <= 36; i++) {
            added.add(new CustomerEntity("Guard Customer %02d".formatted(i), 1 + i % 3, 100, MealType.values()[i % 3]));
        }
        customers.saveAll(added);
        for (CustomerEntity c : added) {
            em.persist(new PauseEntity(c, 2));
        }
        em.flush();
        em.clear();

        Statistics stats = emf.unwrap(SessionFactory.class).getStatistics();
        boolean wasOn = stats.isStatisticsEnabled();
        stats.setStatisticsEnabled(true);
        stats.clear();
        long prepared;
        try {
            List<CustomerEntity> all = customers.findAllByOrderByNameAsc();
            int days = all.stream().mapToInt(c -> c.getPauses().stream().mapToInt(PauseEntity::getDays).sum()).sum();
            prepared = stats.getPrepareStatementCount();
            System.out.println("U14 GUARD findAllByOrderByNameAsc · customers " + all.size() + " · pause days " + days
                    + " · prepareStatementCount " + prepared + " · queryExecutionCount " + stats.getQueryExecutionCount()
                    + " · statistics on before " + wasOn);
        } finally {
            stats.clear();
            stats.setStatisticsEnabled(wasOn);
        }
        assertThat(stats.isStatisticsEnabled()).as("Hibernate statistics put back as found").isEqualTo(wasOn);
        assertThat(prepared).isEqualTo(1L);
    }
}
