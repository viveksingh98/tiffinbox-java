package ev11h;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.MealType;
import jakarta.persistence.EntityManager;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.jdbc.test.autoconfigure.AutoConfigureTestDatabase;
import org.springframework.core.NestedExceptionUtils;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;
import slice.DataSlice;

/**
 * LANE EV11a harness (C11 U11, measure only): ONE class, the database chosen by -Dev11.db = h2 | h2pg | h2pgfull | pg (one label per URL).
 * Every test prints AND asserts the database that answered, and prints how many rows have no created_at.
 */
@DataJpaTest
@ContextConfiguration(classes = DataSlice.class)
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class NewestCustomerIT {

    static final String DB = System.getProperty("ev11.db", "h2");
    static PostgreSQLContainer pg;

    static String urlFor(String label) {
        return switch (label) {
            case "h2" -> "jdbc:h2:mem:tiffinbox;DB_CLOSE_DELAY=-1";
            case "h2pg" -> "jdbc:h2:mem:ev11;DB_CLOSE_DELAY=-1;MODE=PostgreSQL";
            case "h2pgfull" -> "jdbc:h2:mem:ev11;DB_CLOSE_DELAY=-1;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH";
            default -> throw new IllegalArgumentException(label);
        };
    }

    @DynamicPropertySource
    static void db(DynamicPropertyRegistry r) {
        if (DB.equals("pg")) {
            pg = new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
                    .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));
            pg.start();
            r.add("spring.datasource.url", pg::getJdbcUrl);
            r.add("spring.datasource.username", pg::getUsername);
            r.add("spring.datasource.password", pg::getPassword);
        } else {
            r.add("spring.datasource.url", () -> urlFor(DB));
        }
    }

    @AfterAll
    static void stop() { if (pg != null) pg.stop(); }

    @Autowired CustomerEntityRepository customers;
    @Autowired EntityManager em;
    @Autowired JdbcTemplate jdbc;
    @Autowired org.springframework.core.env.Environment env;

    /** Prints AND asserts the database that answered (S11.31): product per label, and the URL's flags per label. */
    private String answered() throws Exception {
        try (var c = jdbc.getDataSource().getConnection()) {
            var md = c.getMetaData();
            String url = md.getURL().replaceAll("localhost:[0-9]+/", "localhost:<port>/");
            String product = md.getDatabaseProductName();
            String asked = env.getProperty("spring.datasource.url");
            String mode = "";
            if (DB.equals("pg")) {
                assertThat(product).as("database under label pg").isEqualTo("PostgreSQL");
            } else {
                assertThat(product).as("database under label " + DB).isEqualTo("H2");
                assertThat(asked).as("url asked for under label " + DB).isEqualTo(urlFor(DB));
                String m = jdbc.queryForObject("select setting_value from information_schema.settings where setting_name = 'MODE'", String.class);
                assertThat(m).as("H2 MODE under label " + DB).isEqualTo(DB.equals("h2") ? "REGULAR" : "PostgreSQL");
                mode = " · H2 MODE " + m;
            }
            return "[" + DB + "] asked " + asked.replaceAll("localhost:[0-9]+/", "localhost:<port>/") + " · answered " + url + " · " + product + " " + md.getDatabaseProductVersion() + mode;
        }
    }

    private String noDate() {
        Integer n = jdbc.queryForObject("select count(*) from customer where created_at is null", Integer.class);
        List<String> byId = jdbc.queryForList("select name from customer where created_at is null order by id", String.class);
        return "rows with no created_at " + n + " " + byId;
    }

    private List<String> newest(String orderBy) {
        customers.save(new CustomerEntity("Kavya", 2, 110, MealType.VEG));
        em.flush();
        em.clear();
        return em.createQuery("select c.name from CustomerEntity c order by " + orderBy, String.class).getResultList();
    }

    /** T1: the tie broken by id. */
    @Test
    void theNewestCustomerTieBrokenById() throws Exception {
        List<String> l = newest("c.createdAt desc, c.id");
        System.out.println("EV11 T1 " + noDate() + " · newest, ties by id " + l + " · the database: " + answered());
        assertThat(l.get(0)).isEqualTo("Kavya");
    }

    /** H / the exercise's broken form / the probe's form without a second key. */
    @Test
    void theNewestCustomerIsTheOneJustAdded() throws Exception {
        List<String> l = newest("c.createdAt desc");
        System.out.println("EV11 H " + noDate() + " · newest, no second key " + l + " · first " + l.get(0) + " · the database: " + answered());
        assertThat(l.get(0)).isEqualTo("Kavya");
    }

    /** X1 solution. */
    @Test
    void theNewestCustomerWithNullsLast() throws Exception {
        List<String> l = newest("c.createdAt desc nulls last");
        System.out.println("EV11 X1-solution " + noDate() + " · newest, nulls last " + l + " · the database: " + answered());
        assertThat(l.get(0)).isEqualTo("Kavya");
    }

    /** X1 near miss: nulls first (one thing changed from the solution). */
    @Test
    void nearMissNullsFirst() throws Exception {
        List<String> l = newest("c.createdAt desc nulls first");
        System.out.println("EV11 X1-nearmiss-nullsfirst " + noDate() + " · newest, nulls first " + l + " · the database: " + answered());
        assertThat(l.get(0)).isEqualTo("Kavya");
    }

    /** X1 near miss: the broken query, the assertion weakened (one thing changed from the broken form). */
    @Test
    void nearMissWeakenedAssertion() throws Exception {
        List<String> l = newest("c.createdAt desc");
        System.out.println("EV11 X1-nearmiss-weakened " + noDate() + " · newest, no second key " + l + " · the database: " + answered());
        assertThat(l).contains("Kavya");
    }

    /** The reverse: Flyway's history named without quotes. */
    @Test
    void flywaysHistoryReadsUnquoted() throws Exception {
        String db = answered();
        try {
            List<String> rows = jdbc.queryForList("select coalesce(cast(\"version\" as varchar), '<null>') || ':' || \"type\" from \"flyway_schema_history\" order by \"installed_rank\"", String.class);
            System.out.println("EV11 R history quoted " + rows.size() + " " + rows + " · the database: " + db);
        } catch (RuntimeException e) {
            System.out.println("EV11 R history quoted: " + e.getClass().getSimpleName() + ": " + String.valueOf(NestedExceptionUtils.getMostSpecificCause(e).getMessage()).lines().findFirst().orElse(""));
        }
        Integer n;
        try {
            n = jdbc.queryForObject("select count(*) from flyway_schema_history", Integer.class);
        } catch (RuntimeException e) {
            System.out.println("EV11 R unquoted history: " + e.getClass().getSimpleName() + ": " + String.valueOf(NestedExceptionUtils.getMostSpecificCause(e).getMessage()).lines().findFirst().orElse("") + " · the database: " + db);
            throw e;
        }
        System.out.println("EV11 R unquoted history rows " + n + " · the database: " + db);
        assertThat(n).isEqualTo(9);
    }

    /** N1: print-only comparisons (no assertion on the values; the database is asserted). */
    @Test
    void whatDidNotDiffer() throws Exception {
        customers.save(new CustomerEntity("anil", 1, 100, MealType.VEG));
        customers.save(new CustomerEntity("Zoya", 1, 100, MealType.VEG));
        em.flush();
        em.clear();
        String db = answered();
        System.out.println("EV11 N1 collation findAllByOrderByNameAsc " + customers.findAllByOrderByNameAsc().stream().map(CustomerEntity::getName).toList());
        String[][] qs = {
                {"avg", "select avg(meals_per_day) from customer"},
                {"intdiv", "select 7 / 2"},
                {"concatnull", "select 'a' || null"},
                {"textequality", "select count(*) from idempotency_key where body = 'x'"}};
        for (String[] q : qs) {
            Object v;
            try { v = jdbc.queryForObject(q[1], Object.class); }
            catch (RuntimeException e) { v = e.getClass().getSimpleName() + ": " + String.valueOf(NestedExceptionUtils.getMostSpecificCause(e).getMessage()).lines().findFirst().orElse(""); }
            String num = v instanceof Number nb ? " (as double " + nb.doubleValue() + ")" : "";
            System.out.println("EV11 N1 " + q[0] + " " + q[1] + " => " + v + num);
        }
        System.out.println("EV11 N1 " + noDate() + " · the database: " + db);
    }
}
