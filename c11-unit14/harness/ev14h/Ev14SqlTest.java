package ev14h;

import org.junit.jupiter.api.MethodOrderer;
import org.junit.jupiter.api.Order;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.TestInfo;
import org.junit.jupiter.api.TestMethodOrder;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import org.springframework.test.context.jdbc.Sql;
import org.springframework.test.context.jdbc.SqlMergeMode;
import org.springframework.test.context.transaction.AfterTransaction;
import org.springframework.test.context.transaction.BeforeTransaction;
import slice.DataSlice;

/** EV14 HARNESS (labelled, ev14h): E14-S @Sql class only, method OVERRIDE, method MERGE, after the rollback - each as the list the test prints. */
@DataJpaTest
@ContextConfiguration(classes = DataSlice.class)
@TestMethodOrder(MethodOrderer.OrderAnnotation.class)
@Sql(statements = "insert into customer (name, meals_per_day, price_per_meal, meal_type) values ('Sql Class', 1, 100, 'VEG')")
class Ev14SqlTest {
    @Autowired JdbcTemplate jdbc;
    String test = "";
    private String sqlRows() { return jdbc.queryForList("select name from customer where name like 'Sql%' order by id", String.class).toString(); }

    @BeforeTransaction void before(TestInfo i) { test = i.getTestMethod().get().getName(); }
    @AfterTransaction void after() { System.out.println("EV14S " + test + " after the rollback: " + sqlRows()); }

    @Test @Order(1) void s1ClassOnly() { System.out.println("EV14S s1ClassOnly inside: " + sqlRows()); }

    @Test @Order(2)
    @Sql(statements = "insert into customer (name, meals_per_day, price_per_meal, meal_type) values ('Sql Method', 1, 100, 'VEG')")
    void s2MethodOverride() { System.out.println("EV14S s2MethodOverride (default OVERRIDE) inside: " + sqlRows()); }

    @Test @Order(3)
    @SqlMergeMode(SqlMergeMode.MergeMode.MERGE)
    @Sql(statements = "insert into customer (name, meals_per_day, price_per_meal, meal_type) values ('Sql Method', 1, 100, 'VEG')")
    void s3MethodMerge() { System.out.println("EV14S s3MethodMerge (MERGE) inside: " + sqlRows()); }
}
