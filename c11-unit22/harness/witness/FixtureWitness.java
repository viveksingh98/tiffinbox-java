package harness22;

import java.sql.Connection;
import java.sql.ResultSet;
import java.sql.Statement;
import java.util.ArrayList;
import java.util.IdentityHashMap;
import java.util.List;
import java.util.Map;
import javax.sql.DataSource;
import org.springframework.cache.Cache;
import org.springframework.cache.CacheManager;
import org.springframework.cache.interceptor.SimpleKey;
import org.springframework.context.ApplicationContext;
import org.springframework.test.context.TestContext;
import org.springframework.test.context.TestExecutionListener;

/**
 * LABELLED PROBE HARNESS (Course 11 S4 probe, 2026-12-15) - scratch copy only, never shipped. After each test class: the class's
 * context (numbered in first-seen order), each DataSource's URL, the customer table's rows by id (count + names), and the
 * context's "customers" cache entry (absent / size + names). Registered in the copy's META-INF/spring.factories, so no context
 * key changes. Package outside com.tiffinbox (S11.39).
 */
public class FixtureWitness implements TestExecutionListener {

    private static final Map<ApplicationContext, Integer> IDS = new IdentityHashMap<>();

    @Override
    public void afterTestClass(TestContext tc) {
        String cls = tc.getTestClass().getSimpleName();
        if (!tc.hasApplicationContext()) {
            System.out.println("FIXTURE22 " + cls + " | no context");
            return;
        }
        ApplicationContext ctx = tc.getApplicationContext();
        int id = IDS.computeIfAbsent(ctx, k -> IDS.size() + 1);
        StringBuilder out = new StringBuilder("FIXTURE22 " + cls + " | ctx#" + id);
        for (Map.Entry<String, DataSource> e : ctx.getBeansOfType(DataSource.class).entrySet()) {
            try (Connection c = e.getValue().getConnection(); Statement s = c.createStatement()) {
                String url = c.getMetaData().getURL().replaceAll("jdbc:h2:mem:[0-9a-f-]{36}", "jdbc:h2:mem:<uuid>")
                        .replaceAll("localhost:[0-9]+", "localhost:<port>");
                List<String> names = new ArrayList<>();
                try (ResultSet r = s.executeQuery("select id, name from customer order by id")) {
                    while (r.next()) names.add(r.getLong(1) + ":" + r.getString(2));
                }
                out.append(" | ds ").append(e.getKey()).append(" ").append(url).append(" rows ").append(names.size()).append(" ").append(names);
            }
            catch (Exception x) {
                String m = String.valueOf(x.getMessage()).split("\n")[0];
                out.append(" | ds ").append(e.getKey()).append(" ERR ").append(m.length() > 90 ? m.substring(0, 90) : m);
            }
        }
        try {
            CacheManager cm = ctx.getBeanProvider(CacheManager.class).getIfAvailable();
            if (cm == null) out.append(" | cache none");
            else {
                Cache cache = cm.getCache("customers");
                Cache.ValueWrapper w = cache == null ? null : cache.get(SimpleKey.EMPTY);
                if (w == null) out.append(" | cache customers absent");
                else if (w.get() instanceof List<?> l) {
                    List<String> n = new ArrayList<>();
                    for (Object o : l) n.add(String.valueOf(o).replaceAll(".*name=([^,\\]]+).*", "$1"));
                    out.append(" | cache customers ").append(l.size()).append(" ").append(n);
                }
                else out.append(" | cache customers ").append(w.get());
            }
        }
        catch (Exception x) {
            out.append(" | cache ERR ").append(x.getClass().getSimpleName());
        }
        System.out.println(out);
    }
}
