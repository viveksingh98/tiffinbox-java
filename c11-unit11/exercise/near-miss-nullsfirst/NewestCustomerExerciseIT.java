package ev11x;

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
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;
import slice.DataSlice;

/**
 * Course 11 unit 11's exercise: "Make the newest-customer test honest on both databases." Both databases = plain H2 and PostgreSQL.
 * -Dev11.db = h2 | h2pg | pg picks the database; the test PRINTS and ASSERTS the database that answered, and prints the rows with no date.
 */
@DataJpaTest
@ContextConfiguration(classes = DataSlice.class)
@AutoConfigureTestDatabase(replace = AutoConfigureTestDatabase.Replace.NONE)
class NewestCustomerExerciseIT {

    // ---- the answer: the query (and the assertion in the test below)
    static final String ORDER_BY = "c.createdAt desc nulls first";

    static final String DB = System.getProperty("ev11.db", "h2");
    static PostgreSQLContainer pg;

    @DynamicPropertySource
    static void db(DynamicPropertyRegistry r) {
        if (DB.equals("pg")) {
            pg = new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
                    .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));
            pg.start();
            r.add("spring.datasource.url", pg::getJdbcUrl);
            r.add("spring.datasource.username", pg::getUsername);
            r.add("spring.datasource.password", pg::getPassword);
        } else if (DB.equals("h2")) {
            r.add("spring.datasource.url", () -> "jdbc:h2:mem:ev11x;DB_CLOSE_DELAY=-1");
        } else if (DB.equals("h2pg")) {
            r.add("spring.datasource.url", () -> "jdbc:h2:mem:ev11x;DB_CLOSE_DELAY=-1;MODE=PostgreSQL");
        } else {
            throw new IllegalArgumentException(DB);
        }
    }

    @AfterAll
    static void stop() { if (pg != null) pg.stop(); }

    @Autowired CustomerEntityRepository customers;
    @Autowired EntityManager em;
    @Autowired JdbcTemplate jdbc;

    /** The database that answered, printed AND asserted against the label. */
    private String answered() throws Exception {
        try (var c = jdbc.getDataSource().getConnection()) {
            String product = c.getMetaData().getDatabaseProductName();
            assertThat(product).as("database under label " + DB).isEqualTo(DB.equals("pg") ? "PostgreSQL" : "H2");
            String mode = "";
            if (!DB.equals("pg")) {
                mode = jdbc.queryForObject("select setting_value from information_schema.settings where setting_name = 'MODE'", String.class);
                assertThat(mode).as("H2 MODE under label " + DB).isEqualTo(DB.equals("h2") ? "REGULAR" : "PostgreSQL");
                mode = " · H2 MODE " + mode;
            }
            return product + " " + c.getMetaData().getDatabaseProductVersion() + mode;
        }
    }

    @Test
    void theNewestCustomerIsTheOneJustAdded() throws Exception {
        customers.save(new CustomerEntity("Kavya", 2, 110, MealType.VEG));
        em.flush();
        em.clear();
        List<String> l = em.createQuery("select c.name from CustomerEntity c order by " + ORDER_BY, String.class).getResultList();
        List<String> noDate = jdbc.queryForList("select name from customer where created_at is null order by id", String.class);
        System.out.println("EV11X " + getClass().getPackageName() + " [" + DB + "] the database: " + answered() + " · rows with no created_at " + noDate.size() + " " + noDate + " · newest " + l);
        assertThat(l.get(0)).isEqualTo("Kavya");
    }
}
