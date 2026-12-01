package c10u08;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Pattern;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.event.EventListener;
import org.springframework.core.env.Environment;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.authentication.event.AbstractAuthenticationFailureEvent;
import org.springframework.security.authentication.event.AuthenticationSuccessEvent;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.stereotype.Component;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/**
 * c10-unit08's harness - never TiffinBox's, never in its jar; on the class path by the receipt, named by --spring.main.sources.
 * The second client on H2 (the rows of app_user through the JdbcTemplate, as unit 06's U06Ctx read customer), two row edits a
 * receipt needs (an outdated cost-4 hash of the user's OWN config-tree password, never printed; enabled false), the authentication
 * events, and a Hibernate StatementInspector (a labelled flag: --spring.jpa.properties.hibernate.session_factory.statement_inspector).
 * A password column is printed by its SHAPE only: '{bcrypt}$2a$NN$' then '<53> (68)' - never a hash; anything else '<other shape ...>'.
 */
@Configuration(proxyBeanMethods = false)
public class U08Ctx {

    static final Pattern BCRYPT = Pattern.compile("^\\{bcrypt\\}\\$2[aby]\\$[0-9]{2}\\$[./A-Za-z0-9]{53}$");

    static String shape(String h) {
        if (h == null) return "NULL";
        if (BCRYPT.matcher(h).matches()) return h.substring(0, 15) + "<" + (h.length() - 15) + "> (" + h.length() + ")";
        return "<other shape, length " + h.length() + ">";
    }

    /** Every SQL string Hibernate prepares (c7-unit12's Insp form); the receipt reads how many name app_user. */
    public static final class Insp implements org.hibernate.resource.jdbc.spi.StatementInspector {
        static final List<String> SEEN = new ArrayList<>();
        @Override public String inspect(String sql) { synchronized (SEEN) { SEEN.add(sql); } return sql; }
    }

    @Component
    public static class Events {
        static final List<String> SEEN = new ArrayList<>();
        @EventListener void failed(AbstractAuthenticationFailureEvent e) {
            synchronized (SEEN) { SEEN.add(e.getClass().getSimpleName() + "(" + e.getException().getClass().getSimpleName() + ")"); } }
        @EventListener void ok(AuthenticationSuccessEvent e) { synchronized (SEEN) { SEEN.add("AuthenticationSuccessEvent(" + e.getAuthentication().getName() + ")"); } }
    }

    @RestController
    public static class Probe {
        private final JdbcTemplate jdbc;
        private final Environment env;
        Probe(JdbcTemplate jdbc, Environment env) { this.jdbc = jdbc; this.env = env; }

        @GetMapping("/probe/users")
        List<String> users() {
            return jdbc.query("select u.username, u.authority, u.enabled, c.name, u.password_hash from app_user u left join customer c on c.id = u.customer_id order by u.username",
                    (r, i) -> r.getString(1) + " " + r.getString(2) + " enabled=" + r.getBoolean(3) + " customer=" + (r.getString(4) == null ? "-" : r.getString(4)) + " " + shape(r.getString(5)));
        }

        @GetMapping("/probe/columns")
        List<String> columns() {
            return jdbc.query("select column_name, data_type, character_maximum_length, is_nullable from information_schema.columns where lower(table_name) = 'app_user' order by ordinal_position",
                    (r, i) -> r.getString(1).toLowerCase(Locale.ROOT) + " " + r.getString(2).toLowerCase(Locale.ROOT) + (r.getObject(3) == null ? "" : "(" + r.getLong(3) + ")") + " " + r.getString(4));
        }

        @GetMapping("/probe/history")
        List<String> history() {
            return jdbc.query("select \"version\", \"description\", \"success\" from \"flyway_schema_history\" where \"version\" is not null order by \"installed_rank\"", (r, i) -> r.getString(1) + " " + r.getString(2) + " " + r.getBoolean(3));
        }

        @GetMapping("/probe/history-markers")
        Integer markers() { return jdbc.queryForObject("select count(*) from \"flyway_schema_history\" where \"version\" is null", Integer.class); }

        @GetMapping("/probe/count")
        Integer count(@RequestParam("name") String name) { return jdbc.queryForObject("select count(*) from app_user where username = ?", Integer.class, name); }

        @GetMapping("/probe/audit")
        List<String> audit() {
            return jdbc.query("select name, meals_per_day, created_by, updated_by from customer order by id",
                    (r, i) -> r.getString(1) + " " + r.getInt(2) + " " + (r.getString(3) == null ? "NULL" : r.getString(3)) + "/" + (r.getString(4) == null ? "NULL" : r.getString(4)));
        }

        /** The user's row gets a cost-4 {bcrypt} hash of the user's OWN config-tree password (read here, never printed): an outdated encoding. */
        @PostMapping("/probe/outdate")
        String outdate(@RequestParam("user") String user) {
            String pw = env.getProperty("tiffinbox.users." + user.toLowerCase(Locale.ROOT));
            if (pw == null) return "no config-tree password for " + user;
            jdbc.update("update app_user set password_hash = ? where username = ?", "{bcrypt}" + new BCryptPasswordEncoder(4).encode(pw.strip()), user);
            return user + " " + shape(jdbc.queryForObject("select password_hash from app_user where username = ?", String.class, user));
        }

        @PostMapping("/probe/enabled")
        String enabled(@RequestParam("user") String user, @RequestParam("value") boolean value) {
            return user + " enabled=" + value + " rows " + jdbc.update("update app_user set enabled = ? where username = ?", value, user);
        }

        @GetMapping("/probe/events")
        List<String> events() { synchronized (Events.SEEN) { List<String> l = new ArrayList<>(Events.SEEN); Events.SEEN.clear(); return l; } }

        @PostMapping("/probe/stmts/reset")
        String reset() { synchronized (Insp.SEEN) { Insp.SEEN.clear(); } return "reset"; }

        /** The statements Hibernate prepared since the reset, this request's own sign-in included (it runs before the handler). */
        @GetMapping("/probe/stmts")
        Map<String, Object> stmts() {
            synchronized (Insp.SEEN) {
                long au = Insp.SEEN.stream().filter(s -> s.toLowerCase(Locale.ROOT).contains("app_user")).count();
                long sel = Insp.SEEN.stream().filter(s -> s.toLowerCase(Locale.ROOT).contains("app_user") && s.toLowerCase(Locale.ROOT).startsWith("select")).count();
                Map<String, Object> m = new java.util.LinkedHashMap<>(); m.put("appUserStatements", au); m.put("appUserSelects", sel); m.put("allStatements", Insp.SEEN.size()); return m;
            }
        }
    }
}
