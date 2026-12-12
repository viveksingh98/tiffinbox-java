package ev10h;

import static org.assertj.core.api.Assertions.assertThat;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;
import org.testcontainers.DockerClientFactory;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

/** Course 11 unit 10 harness (EV10a's, filed in harness/ev10h; copied into a scratch copy only, never into the anchor) (LABELLED): one reusable PostgreSQL by digest, label c11.reuse=<run label>, 127.0.0.1, Docker-picked port. */
class ReuseIT {
    @Test
    void reuse() throws Exception {
        String label = System.getProperty("ev10.label", "none");
        boolean withReuse = !"false".equals(System.getProperty("ev10.withReuse", "true"));
        String fixedName = System.getProperty("ev10.name", "");
        PostgreSQLContainer pg = new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
            .withLabel("c11.reuse", label)
            .withReuse(withReuse)
            .withCreateContainerCmdModifier(cmd -> {
                cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432)));
                if (!fixedName.isEmpty()) cmd.withName(fixedName);
            });
        System.out.println("tcSession " + DockerClientFactory.SESSION_ID);
        pg.start();
        String id = pg.getContainerId();
        System.out.println("EV10 id " + id);
        List<String> before = new ArrayList<>();
        try (Connection c = DriverManager.getConnection(pg.getJdbcUrl(), pg.getUsername(), pg.getPassword()); Statement s = c.createStatement()) {
            s.execute("create table if not exists ev10_runs (run varchar(40))");
            try (ResultSet rs = s.executeQuery("select run from ev10_runs order by run")) { while (rs.next()) before.add(rs.getString(1)); }
            s.execute("insert into ev10_runs values ('" + System.getProperty("ev10.run", "?") + "')");
            System.out.println("EV10 database: " + c.getMetaData().getDatabaseProductName());
        }
        System.out.println("EV10 label " + label + " withReuse " + withReuse + " env TESTCONTAINERS_REUSE_ENABLE=" + System.getenv("TESTCONTAINERS_REUSE_ENABLE")
            + " fingerprint " + id.substring(0, 4) + " rows before this run = " + before + " wrote " + System.getProperty("ev10.run", "?"));
        if (!"true".equals(System.getenv("TESTCONTAINERS_REUSE_ENABLE")) || !withReuse) {
            pg.stop();
            System.out.println("EV10 stopped by the test (reuse not in effect)");
        }
        assertThat(id).isNotEmpty();
    }
}
