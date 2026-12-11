package u06;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.junit.jupiter.api.Test;
import org.testcontainers.DockerClientFactory;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

/**
 * Course 11 unit 06 "Docker for Testers" — HARNESS (the probe's S2LifecycleIT#hold / #leak, LANE PROBE-S2 2026-12-11, cut to the two U06
 * methods and pointed at PostgreSQL both times). It lives in package u06, OUTSIDE com.tiffinbox (S11.21 / S11.33), and is copied by
 * receipts.sh into a LABELLED scratch copy of ../c11-unit04/after - never into c11-tiffinbox. Run one method at a time in Surefire's
 * container-tests execution (-Dtest=U06LifecycleIT#hold). The image is the anchor's PostgreSQL digest (CustomerEntityRepositoryIT,
 * CustomerAggregatesIT); 127.0.0.1 with a port Docker picks. Prints the Testcontainers session id, the container id and this JVM's pid (the
 * receipts mask all three), never a password.
 */
class U06LifecycleIT {

    static final String PG = "postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873";

    static PostgreSQLContainer postgres() {
        return new PostgreSQLContainer(DockerImageName.parse(PG).asCompatibleSubstituteFor("postgres"))
                .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig()
                        .withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));
    }

    /** K1 / C1-C4: a PostgreSQL held while the four commands run against it from outside; the receipt SIGKILLs this JVM during the hold. */
    @Test
    void hold() throws Exception {
        var pg = postgres();
        pg.start();
        System.out.println("U06LIFE hold session " + DockerClientFactory.SESSION_ID + " container " + pg.getContainerId()
                + " pid " + ProcessHandle.current().pid());
        System.out.flush();
        Thread.sleep(Long.getLong("u06.hold", 0) * 1000);
        pg.stop();
        System.out.println("U06LIFE hold stopped by the test");
    }

    /** L1: started, never stopped by the test - what a normal JVM exit leaves with Ryuk off. */
    @Test
    void leak() {
        var pg = postgres();
        pg.start();
        System.out.println("U06LIFE leak session " + DockerClientFactory.SESSION_ID + " container " + pg.getContainerId()
                + " (never stopped by the test)");
    }
}
