package ev08h;

import java.util.Map;
import java.util.TreeMap;
import java.util.regex.Pattern;
import org.flywaydb.core.Flyway;
import org.springframework.boot.autoconfigure.service.connection.ConnectionDetails;
import org.springframework.boot.jdbc.autoconfigure.JdbcConnectionDetails;
import org.springframework.context.ApplicationContext;
import org.springframework.jdbc.core.JdbcTemplate;
import org.testcontainers.DockerClientFactory;

/** LANE EV08a harness (LABELLED, outside com.tiffinbox): one named method per print. */
public final class Ev08Report {
    private Ev08Report() {}
    static final Pattern PG = Pattern.compile("jdbc:postgresql://localhost:[0-9]{2,5}/test\\?loggerLevel=OFF");
    static final Pattern H2 = Pattern.compile("jdbc:h2:mem:[0-9a-f-]{36}.*");

    static String mask(String u) {
        String shape = PG.matcher(u).matches() ? "pg-shape-ok" : H2.matcher(u).matches() ? "h2-uuid-shape-ok" : "shape-OTHER";
        return u.replaceAll("localhost:[0-9]+/", "localhost:<port>/").replaceAll("jdbc:h2:mem:[0-9a-f-]{36}", "jdbc:h2:mem:<uuid>") + " [" + shape + "]";
    }

    /** The database that answered, read off a connection of the context's DataSource. */
    static String databaseThatAnswered(JdbcTemplate jdbc) throws Exception {
        try (var c = jdbc.getDataSource().getConnection()) {
            return c.getMetaData().getDatabaseProductName();
        }
    }

    static void wiring(String way, ApplicationContext ctx, JdbcTemplate jdbc) throws Exception {
        String url;
        try (var c = jdbc.getDataSource().getConnection()) { url = mask(c.getMetaData().getURL()); }
        StringBuilder cd = new StringBuilder();
        String[] names = ctx.getBeanNamesForType(JdbcConnectionDetails.class);
        for (String n : names) {
            var d = ctx.getBean(n, JdbcConnectionDetails.class);
            cd.append(n).append('=').append(d.getClass().getName().replaceAll("\\$\\$.*", "")).append(" jdbcUrl=").append(mask(d.getJdbcUrl())).append(' ');
        }
        String fu = "(no Flyway bean)";
        var fl = ctx.getBeanProvider(Flyway.class).getIfAvailable();
        if (fl != null) try (var c = fl.getConfiguration().getDataSource().getConnection()) { fu = mask(c.getMetaData().getURL()) + " applied " + fl.info().applied().length; }
        String prop = ctx.getEnvironment().getProperty("spring.datasource.url", "(unset)");
        System.out.println("EV08W [" + way + "] the database: " + url + " · " + databaseThatAnswered(jdbc));
        System.out.println("EV08W [" + way + "] spring.datasource.url=" + (prop.startsWith("jdbc:postgresql") ? mask(prop) : prop));
        System.out.println("EV08W [" + way + "] JdbcConnectionDetails beans " + names.length + " " + cd + "· Flyway's DataSource " + fu);
        System.out.println("tcSession " + DockerClientFactory.SESSION_ID);
    }

    /** C1: the ConnectionDetails beans of one context - name = class, sorted by name. */
    static Map<String, String> connectionDetailsBeans(ApplicationContext ctx) {
        Map<String, String> m = new TreeMap<>();
        ctx.getBeansOfType(ConnectionDetails.class, false, false).forEach((n, b) -> m.put(n, b.getClass().getName().replaceAll("\\$\\$.*", "")));
        return m;
    }
}
