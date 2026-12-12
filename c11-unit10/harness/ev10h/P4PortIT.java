package ev10h;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.junit.jupiter.api.Test;
import org.testcontainers.DockerClientFactory;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

/** Course 11 unit 10 harness (EV10a's, filed in harness/ev10h; copied into a scratch copy only, never into the anchor) (LABELLED): P4 — a PostgreSQL asking for a FIXED host port (ev10.port, 22190-22199) or a Docker-picked one (ev10.port unset); held open until the other build's container has been asked for (a hold, not a readiness wait). */
class P4PortIT {
    @Test
    void port() throws Exception {
        String p = System.getProperty("ev10.port", "");
        PostgreSQLContainer pg = new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
            .withLabel("c11.ev10", System.getProperty("ev10.label", "none"))
            .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(p.isEmpty()
                ? new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))
                : new PortBinding(Ports.Binding.bindIpAndPort("127.0.0.1", Integer.parseInt(p)), new ExposedPort(5432))));
        System.out.println("tcSession " + DockerClientFactory.SESSION_ID);
        try {
            pg.start();
            System.out.println("EV10P4 " + System.getProperty("ev10.run") + " STARTED fixed=" + (p.isEmpty() ? "docker-picked" : p));
            Thread.sleep(Long.getLong("ev10.hold", 25000L));
        } catch (Throwable t) {
            System.out.println("EV10P4 " + System.getProperty("ev10.run") + " LOST " + t.getClass().getName());
            for (Throwable c = t.getCause(); c != null; c = c.getCause()) System.out.println("EV10P4 cause " + c.getClass().getName());
            throw t;
        } finally {
            pg.stop();
        }
    }
}
