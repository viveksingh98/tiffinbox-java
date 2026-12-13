package ev14h;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.MealType;
import jakarta.persistence.EntityManager;
import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestInfo;
import org.junit.jupiter.api.TestMethodOrder;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import org.springframework.test.context.transaction.AfterTransaction;
import org.springframework.test.context.transaction.BeforeTransaction;
import org.springframework.test.context.transaction.TestTransaction;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;
import slice.DataSlice;

/** EV14 HARNESS (labelled, package ev14h, outside com.tiffinbox - S11.39): E14-R rollback as counts, E14-F the bug rollback hides, E14-N REQUIRES_NEW (cleaned). */
@DataJpaTest
@ContextConfiguration(classes = DataSlice.class)
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
class Ev14DataTest {
    @Autowired CustomerEntityRepository customers;
    @Autowired EntityManager em;
    @Autowired JdbcTemplate jdbc;
    @Autowired PlatformTransactionManager tm;
    String test = "";

    private int rows() { return jdbc.queryForObject("select count(*) from customer", Integer.class); }

    @BeforeTransaction void before(TestInfo info) { test = info.getTestMethod().get().getName(); System.out.println("EV14 " + test + " rows before the test's transaction: " + rows()); }

    @AfterTransaction void after() {
        System.out.println("EV14 " + test + " rows after the test's rollback: " + rows());
        if (test.equals("n1RequiresNewSurvives")) {
            int left = jdbc.update("delete from customer where name = 'Survivor'");   // outside any transaction: autocommit (S11.5: leave the database as found)
            System.out.println("EV14 n1RequiresNewSurvives CLEANUP deleted " + left + " · rows after the cleanup: " + rows() + " · Survivor rows " + jdbc.queryForObject("select count(*) from customer where name = 'Survivor'", Integer.class));
            assertThat(jdbc.queryForObject("select count(*) from customer where name = 'Survivor'", Integer.class)).isZero();
        }
    }

    @Test @Order(1)
    void r0Database() throws Exception {
        try (var c = jdbc.getDataSource().getConnection()) {
            String p = c.getMetaData().getDatabaseProductName();
            System.out.println("EV14 r0Database " + p + " " + c.getMetaData().getDatabaseProductVersion() + " · TestTransaction.isActive " + TestTransaction.isActive() + " · flaggedForRollback " + TestTransaction.isFlaggedForRollback());
            assertThat(p).isEqualTo("H2");
        }
    }

    @Test @Order(2)
    void r1RollbackRemovesTheRow() {
        customers.save(new CustomerEntity("Rolled Back", 1, 100, MealType.VEG));
        System.out.println("EV14 r1RollbackRemovesTheRow rows inside the test after save: " + rows());
    }

    @Test @Order(3)
    void f1RenameToATakenNameNoFlush() {
        var ravi = customers.findByName("Ravi").orElseThrow();
        ravi.change("Meera", ravi.getMealsPerDay(), ravi.getPricePerMeal(), ravi.getMealType());
        System.out.println("EV14 f1RenameToATakenNameNoFlush renamed Ravi to Meera, no flush · Meera rows in the database now " + jdbc.queryForObject("select count(*) from customer where name = 'Meera'", Integer.class));
    }

    @Test @Order(4)
    void f2RenameToATakenNameFlush() {
        var ravi = customers.findByName("Ravi").orElseThrow();
        ravi.change("Meera", ravi.getMealsPerDay(), ravi.getPricePerMeal(), ravi.getMealType());
        try { em.flush(); System.out.println("EV14 f2 flushed: no error"); }
        catch (RuntimeException e) { System.out.println("EV14 f2RenameToATakenNameFlush RED " + e.getClass().getName() + ": " + String.valueOf(e.getMessage()).replace("\n", " | ")); throw e; }
    }

    /** The INSERT twin: a NEW customer with a taken name, saved, never flushed by the test. */
    @Test @Order(5)
    void f3InsertTwinNoFlush() {
        try { customers.save(new CustomerEntity("Meera", 1, 100, MealType.VEG)); System.out.println("EV14 f3InsertTwinNoFlush saved without an error"); }
        catch (RuntimeException e) { System.out.println("EV14 f3InsertTwinNoFlush RED at save(), no flush: " + e.getClass().getName() + ": " + String.valueOf(e.getMessage()).replace("\n", " | ")); throw e; }
    }

    @Test @Order(6)
    void n1RequiresNewSurvives() {
        var tt = new TransactionTemplate(tm);
        tt.setPropagationBehavior(TransactionDefinition.PROPAGATION_REQUIRES_NEW);
        tt.executeWithoutResult(s -> jdbc.update("insert into customer (name, meals_per_day, price_per_meal, meal_type) values ('Survivor', 1, 100, 'VEG')"));
        System.out.println("EV14 n1RequiresNewSurvives rows inside the test after a REQUIRES_NEW insert: " + rows());
    }

    @Test @Order(7)
    void n2NextTestSeesNothingLeft() {
        System.out.println("EV14 n2NextTestSeesNothingLeft Survivor rows " + jdbc.queryForObject("select count(*) from customer where name = 'Survivor'", Integer.class));
    }
}
