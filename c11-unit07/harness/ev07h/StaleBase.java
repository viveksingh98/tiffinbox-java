package ev07h;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jdbc.test.autoconfigure.DataJdbcTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;
import slice.JdbcSlice;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;

/** Course 11 unit 07 harness (LABELLED copy only, package ev07h - outside com.tiffinbox) (T1, the stale-container trap): a base class's @Container static field, two subclasses, one cached context. */
@DataJdbcTest(properties = "spring.test.database.replace=none")
@ContextConfiguration(classes = JdbcSlice.class)
@Testcontainers
abstract class StaleBase {
    @Container
    static PostgreSQLContainer postgres = new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
            .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));

    @DynamicPropertySource
    static void props(DynamicPropertyRegistry r) {
        r.add("spring.datasource.url", postgres::getJdbcUrl);
        r.add("spring.datasource.username", postgres::getUsername);
        r.add("spring.datasource.password", postgres::getPassword);
    }

    @Autowired JdbcTemplate jdbc;

    @Test
    void answers() throws Exception {
        System.out.println("EV07 STALE " + getClass().getSimpleName() + " container now " + postgres.getContainerId().substring(0, 4) + " mapped " + postgres.getMappedPort(5432));
        try (var c = jdbc.getDataSource().getConnection()) {
            System.out.println("EV07 STALE " + getClass().getSimpleName() + " the database: " + c.getMetaData().getURL() + " · " + c.getMetaData().getDatabaseProductName());
        }
        System.out.println("EV07 STALE " + getClass().getSimpleName() + " customers " + jdbc.queryForObject("select count(*) from customer", Integer.class));
    }
}
