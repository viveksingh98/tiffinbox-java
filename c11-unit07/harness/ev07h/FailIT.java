package ev07h;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.junit.jupiter.api.Test;
import org.testcontainers.DockerClientFactory;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.wait.strategy.Wait;
import org.testcontainers.utility.DockerImageName;

/** Course 11 unit 07 harness (LABELLED copy only, package ev07h - outside com.tiffinbox) (F1, F2): each method run by -Dtest=FailIT#method; prints its session id first; never pulls. */
class FailIT {
    static final String PG = "postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873";
    static PortBinding loop(int p) { return new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(p)); }

    /** F1: a wait strategy waiting for a line PostgreSQL never prints. */
    @Test
    void wrongWait() {
        System.out.println("EV07FAIL wrongWait tcSession " + DockerClientFactory.SESSION_ID);
        var pg = new GenericContainer<>(DockerImageName.parse(PG).asCompatibleSubstituteFor("postgres")).withExposedPorts(5432)
                .withEnv("POSTGRES_PASSWORD", "ev07-not-a-secret").withImagePullPolicy(name -> false)
                .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(loop(5432)))
                .waitingFor(Wait.forLogMessage(".*a line postgres never prints.*", 1).withStartupTimeout(java.time.Duration.ofSeconds(12)));
        pg.start();
    }

    /** F2: an image that is not on the machine, with pulling switched off. */
    @Test
    void imageAbsent() {
        System.out.println("EV07FAIL imageAbsent tcSession " + DockerClientFactory.SESSION_ID);
        var c = new GenericContainer<>(DockerImageName.parse("c11ev07.invalid/absent:never")).withImagePullPolicy(name -> false).withExposedPorts(5432)
                .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(loop(5432)));
        c.start();
    }
}
