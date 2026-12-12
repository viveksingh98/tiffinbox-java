package ev07h;

import java.util.Map;
import java.util.TreeMap;

import org.springframework.boot.autoconfigure.service.connection.ConnectionDetails;
import org.springframework.context.ApplicationContext;
import org.springframework.test.context.TestContext;
import org.springframework.test.context.TestExecutionListener;
import org.testcontainers.DockerClientFactory;

/** Course 11 unit 07 harness (LABELLED copy only, package ev07h - outside com.tiffinbox) (LABELLED copy only, outside com.tiffinbox): per test class, the context's identity, its bean count, its
 *  ConnectionDetails bean names, the Testcontainers session id, and slice.SharedPostgres's container id fingerprint (first 4 hex) if it exists. */
public class Ev07Census implements TestExecutionListener {
    @Override
    public void afterTestClass(TestContext tc) {
        String session;
        try { session = DockerClientFactory.SESSION_ID; } catch (Throwable t) { session = "unavailable"; }
        if (!tc.hasApplicationContext()) { System.out.println("EV07CENSUS " + tc.getTestClass().getSimpleName() + " no context · tcSession " + session); return; }
        ApplicationContext ctx = tc.getApplicationContext();
        Map<String, String> cd = new TreeMap<>();
        for (var e : ctx.getBeansOfType(ConnectionDetails.class, false, false).entrySet()) cd.put(e.getKey(), e.getValue().getClass().getSimpleName());
        String fp = "none";
        try {
            Class<?> sp = Class.forName("slice.SharedPostgres");
            Object c = sp.getField("postgres").get(null);
            String id = (String) c.getClass().getMethod("getContainerId").invoke(c);
            fp = id == null ? "null" : id.substring(0, 4);
        } catch (ClassNotFoundException e) { fp = "no-class"; } catch (Throwable t) { fp = "err " + t.getClass().getSimpleName(); }
        System.out.println("EV07CENSUS " + tc.getTestClass().getSimpleName() + " ctx@" + Integer.toHexString(System.identityHashCode(ctx))
                + " beans " + ctx.getBeanDefinitionCount() + " connectionDetails " + cd.keySet() + " sharedFp " + fp + " tcSession " + session);
    }
}
