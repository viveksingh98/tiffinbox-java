package slice;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

/**
 * Course 11, unit 07: one PostgreSQL definition for the suite's two PostgreSQL tests, CustomerEntityRepositoryIT and
 * CustomerAggregatesIT. Each imports it with {@code @ImportTestcontainers(SharedPostgres.class)}: Spring Boot finds the static
 * Container field by its type (no {@code @Container} needed - no JUnit extension manages it) and makes it a bean of the test's
 * context. The container starts with the first context that imports it and is stopped when the contexts close, at the end of
 * the test JVM - not after a class's last test. {@code @ServiceConnection} hands its URL, user and password to each slice's
 * DataSource.
 *
 * <p>The image by its digest; the port published on 127.0.0.1 with a host port Docker picks (Course 11, unit 02).
 * Each slice test still runs in a transaction it rolls back, so the two classes share the database, not their test data.
 */
public interface SharedPostgres {

    @ServiceConnection
    PostgreSQLContainer postgres = new PostgreSQLContainer(
            DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
            .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(
                    new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));
}
