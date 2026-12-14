package devtime;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.context.annotation.Bean;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

/**
 * Course 11, unit 08 (2026-12-12): TiffinBox for development, started from its own main on a real PostgreSQL that is a bean
 * container. Run it from the repository root:
 * {@code mvn -pl tiffinbox-web spring-boot:test-run -Dspring-boot.run.main-class=devtime.TestTiffinBoxApp},
 * after the parent and core are installed ({@code mvn -N install}, then {@code mvn -pl tiffinbox-core install}).
 *
 * <p>Why the package {@code devtime} and not {@code com.tiffinbox.web}: {@code TiffinBoxApp} scans {@code com.tiffinbox} with a bare
 * component scan, so a test configuration placed under it is picked up by the test contexts too, and then {@code mvn package} starts
 * PostgreSQL containers it never asked for. Out here, {@code package} starts none.
 */
public class TestTiffinBoxApp {

    public static void main(String[] args) {
        SpringApplication.from(com.tiffinbox.web.TiffinBoxServer::main).with(DevContainers.class).run(args);
    }

    @TestConfiguration(proxyBeanMethods = false)
    static class DevContainers {

        @Bean
        @ServiceConnection
        PostgreSQLContainer postgres() {
            return new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
                    .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));
        }
    }
}
