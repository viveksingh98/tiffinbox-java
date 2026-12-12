package ev11h;

import java.sql.DriverManager;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

import com.github.dockerjava.api.model.ExposedPort;
import com.github.dockerjava.api.model.PortBinding;
import com.github.dockerjava.api.model.Ports;
import org.flywaydb.core.Flyway;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

/**
 * LANE EV11a harness (C11-3): the pinned sentence's two halves on FOUR labelled URLs, one label per URL - h2, h2pg (MODE=PostgreSQL alone),
 * h2pgfull (MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH), pg (PostgreSQL by the anchor's digest). Flyway's API over
 * ev11h/mig/autoinc (Course 7 U36's V1 with its id lines set back to Course 7 U03's old line) and ev11h/mig/fail (Course 7 U36's V1, V2, V3,
 * git-shown). Print only; each line prints the label, the URL and the database that answered.
 */
class PinnedHalvesIT {

    static PostgreSQLContainer pg;

    @BeforeAll
    static void start() {
        pg = new PostgreSQLContainer(DockerImageName.parse("postgres@sha256:77f585114c32fbca283dc835b0596f4e52b51b4c6662d7810b2f4084f60a1873").asCompatibleSubstituteFor("postgres"))
                .withCreateContainerCmdModifier(cmd -> cmd.getHostConfig().withPortBindings(new PortBinding(Ports.Binding.bindIp("127.0.0.1"), new ExposedPort(5432))));
        pg.start();
    }

    @AfterAll
    static void stop() { pg.stop(); }

    static int n = 0;

    /** The message's first line; for H2's syntax errors, the text around its [*] marker instead (the whole statement is in the message). */
    static String firstLine(String m) {
        m = String.valueOf(m);
        int i = m.indexOf("[*]");
        if (i >= 0) return m.lines().findFirst().orElse("").replaceAll("\\s*\"--.*", "") + " ... " + m.substring(Math.max(0, i - 40), Math.min(m.length(), i + 40)).replace("\n", " ").replace("\\000a", " ") + " ...";
        return m.lines().findFirst().orElse("");
    }

    private void run(String label, String folder) throws Exception {
        n++;
        String url, user, pw;
        switch (label) {
            case "h2" -> { url = "jdbc:h2:mem:pin" + n + ";DB_CLOSE_DELAY=-1"; user = "sa"; pw = ""; }
            case "h2pg" -> { url = "jdbc:h2:mem:pin" + n + ";DB_CLOSE_DELAY=-1;MODE=PostgreSQL"; user = "sa"; pw = ""; }
            case "h2pgfull" -> { url = "jdbc:h2:mem:pin" + n + ";DB_CLOSE_DELAY=-1;MODE=PostgreSQL;DATABASE_TO_LOWER=TRUE;DEFAULT_NULL_ORDERING=HIGH"; user = "sa"; pw = ""; }
            default -> { url = pg.getJdbcUrl(); user = pg.getUsername(); pw = pg.getPassword(); }
        }
        Flyway f = Flyway.configure().dataSource(url, user, pw).locations("classpath:ev11h/mig/" + folder).cleanDisabled(false).load();
        f.clean();
        String outcome;
        try {
            var r = f.migrate();
            outcome = "ACCEPTED migrationsExecuted=" + r.migrationsExecuted;
        } catch (RuntimeException e) {
            Throwable c = e;
            String state = "none";
            while (c.getCause() != null) { c = c.getCause(); if (c instanceof SQLException s && s.getSQLState() != null) state = s.getSQLState(); }
            if (c instanceof SQLException s && s.getSQLState() != null) state = s.getSQLState();
            outcome = "REFUSED " + e.getClass().getSimpleName() + " / cause " + c.getClass().getName() + " SQLSTATE " + state + ": " + firstLine(c.getMessage());
        }
        List<String> history = new ArrayList<>();
        String columns;
        try (var c = DriverManager.getConnection(url, user, pw)) {
            var md = c.getMetaData();
            try (var rs = c.createStatement().executeQuery("select \"version\", \"success\", \"type\", \"description\" from \"flyway_schema_history\" order by \"installed_rank\"")) {
                while (rs.next()) history.add(rs.getString(1) == null ? "<" + rs.getString(3) + " '" + rs.getString(4) + "'>:" + rs.getBoolean(2) : rs.getString(1) + ":" + rs.getBoolean(2));
            } catch (Exception e) { history.add("(no history: " + String.valueOf(e.getMessage()).lines().findFirst().orElse("") + ")"); }
            try (var rs = md.getColumns(null, null, md.storesUpperCaseIdentifiers() ? "CUSTOMER" : "customer", null)) {
                List<String> cols = new ArrayList<>();
                while (rs.next()) cols.add(rs.getString("COLUMN_NAME").toLowerCase());
                columns = String.join(",", cols);
            }
            String mode = "";
            if (md.getDatabaseProductName().equals("H2")) {
                try (var rs = c.createStatement().executeQuery("select setting_name, setting_value from information_schema.settings where setting_name in ('MODE', 'DATABASE_TO_LOWER', 'DEFAULT_NULL_ORDERING') order by setting_name")) {
                    while (rs.next()) mode += " " + rs.getString(1) + "=" + rs.getString(2);
                }
                mode = " · H2 settings" + mode;
            }
            System.out.println("EV11PIN [" + label + "] " + folder + " asked " + url.replaceAll("localhost:[0-9]+/", "localhost:<port>/") + mode + " · url " + md.getURL().replaceAll("localhost:[0-9]+/", "localhost:<port>/")
                    + " · the database: " + md.getDatabaseProductName() + " " + md.getDatabaseProductVersion() + " -> " + outcome
                    + " · history " + history.size() + " " + history + " · customer columns [" + columns + "]");
        }
    }

    @Test
    void firstHalfAutoIncrementLine() throws Exception {
        System.out.println("EV11PIN Flyway jar " + new java.io.File(Flyway.class.getProtectionDomain().getCodeSource().getLocation().getPath()).getName() + " · H2 " + org.h2.engine.Constants.FULL_VERSION);
        for (String l : new String[] {"h2", "h2pg", "h2pgfull", "pg"}) run(l, "autoinc");
    }

    @Test
    void secondHalfHalfAppliedMigration() throws Exception {
        for (String l : new String[] {"h2", "h2pg", "h2pgfull", "pg"}) run(l, "fail");
    }
}
