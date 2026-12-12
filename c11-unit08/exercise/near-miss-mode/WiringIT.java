package ev08x;

import static org.assertj.core.api.Assertions.assertThat;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;
import slice.DataSlice;

/** Course 11, unit 08 exercise: NEAR MISS - H2 in PostgreSQL mode, so the name check might be dodged. */
@DataJpaTest(properties = {"spring.test.database.replace=none", "spring.datasource.url=jdbc:h2:mem:ex08;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH"})
@ContextConfiguration(classes = DataSlice.class)
@Testcontainers
class WiringIT {

    @Container
    static PostgreSQLContainer postgres = new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
            .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));

    @Autowired JdbcTemplate jdbc;

    @Test
    void savesOnTheRealDatabase() throws Exception {
        String db;
        try (var c = jdbc.getDataSource().getConnection()) {
            db = c.getMetaData().getDatabaseProductName();
        }
        System.out.println("EX08 the database that answered: " + db);
        assertThat(db).as("the database that answered").isEqualTo("PostgreSQL");
    }
}
