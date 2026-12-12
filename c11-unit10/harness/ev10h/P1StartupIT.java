package ev10h;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.env.Environment;
import org.testcontainers.DockerClientFactory;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

/** Course 11 unit 10 harness (EV10a's, filed in harness/ev10h; copied into a scratch copy only, never into the anchor) (LABELLED): ONE context holding two bean containers (PostgreSQL + Redis, local images by digest), no auto-configuration. */
@SpringBootTest(classes = P1StartupIT.Two.class)
class P1StartupIT {
    @Configuration(proxyBeanMethods = false)
    static class Two {
        @Bean
        PostgreSQLContainer postgres() {
            return new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
                .withLabel("c11.ev10", System.getProperty("ev10.label", "none"))
                .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));
        }

        @Bean
        GenericContainer<?> redis() {
            return new GenericContainer<>(DockerImageName.parse("redis@sha256:7958cfbb9d152f87dadfbc89f1b0b15938f0b81ff8982feb327476f4911935c3"))
                .withExposedPorts(6379)
                .withLabel("c11.ev10", System.getProperty("ev10.label", "none"))
                .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(6379))));
        }
    }

    @Autowired Environment env;
    @Autowired PostgreSQLContainer postgres;
    @Autowired GenericContainer<?> redis;

    @Test
    void both() {
        System.out.println("tcSession " + DockerClientFactory.SESSION_ID);
        System.out.println("EV10P1 spring.testcontainers.beans.startup=" + env.getProperty("spring.testcontainers.beans.startup") + " postgres running " + postgres.isRunning() + " redis running " + redis.isRunning());
    }
}
