package ev11h;

import javax.sql.DataSource;

import org.springframework.test.context.TestContext;
import org.springframework.test.context.TestExecutionListener;

/** LANE EV11a harness: once per test class with a context (after its first test method), the database that answered (product, version, URL shape). */
public class DbAnswered implements TestExecutionListener {

    private static final java.util.Set<Class<?>> SEEN = java.util.concurrent.ConcurrentHashMap.newKeySet();

    /** Once per test class, after its first test method (before any @AfterAll stops a container). */
    @Override
    public void afterTestMethod(TestContext tc) throws Exception {
        if (!tc.hasApplicationContext() || !SEEN.add(tc.getTestClass())) return;
        var ctx = tc.getApplicationContext();
        if (ctx.getBeanNamesForType(DataSource.class).length == 0) { System.out.println("EV11DB " + tc.getTestClass().getSimpleName() + " no DataSource"); return; }
        try (var c = ctx.getBean(DataSource.class).getConnection()) {
            var md = c.getMetaData();
            System.out.println("EV11DB " + tc.getTestClass().getSimpleName() + " · the database: " + md.getDatabaseProductName() + " " + md.getDatabaseProductVersion()
                    + " · " + md.getURL().replaceAll("(localhost|127\\.0\\.0\\.1):[0-9]+/", "$1:<port>/"));
        }
    }
}
