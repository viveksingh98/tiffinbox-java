package ev08h;

import static org.assertj.core.api.Assertions.assertThat;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.context.ApplicationContext;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.ContextConfiguration;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;
import slice.DataSlice;

/** LANE EV08a harness (LABELLED): W3NeitherCheckedIT. */
@DataJpaTest
@ContextConfiguration(classes = DataSlice.class)
@Testcontainers
class W3NeitherCheckedIT {
    @Container static PostgreSQLContainer postgres = new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres")).withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));

    @Autowired ApplicationContext ctx;
    @Autowired JdbcTemplate jdbc;

    @Test
    void wired() throws Exception {
        Ev08Report.wiring("W3NeitherCheckedIT (container running: " + postgres.isRunning() + ")", ctx, jdbc);
        assertThat(Ev08Report.databaseThatAnswered(jdbc)).as("the database that answered").isEqualTo("PostgreSQL");
    }
}
