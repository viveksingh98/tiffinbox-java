package ev08h;

import org.springframework.test.context.TestContext;
import org.springframework.test.context.TestExecutionListener;
import org.testcontainers.DockerClientFactory;

/** LANE EV08a harness: per test class, its context's ConnectionDetails beans (Ev08Report.connectionDetailsBeans) + the TC session id. */
public class Ev08Census implements TestExecutionListener {
    @Override
    public void afterTestClass(TestContext tc) {
        if (!tc.hasApplicationContext()) { System.out.println("EV08C " + tc.getTestClass().getSimpleName() + " no context"); return; }
        var m = Ev08Report.connectionDetailsBeans(tc.getApplicationContext());
        System.out.println("EV08C " + tc.getTestClass().getSimpleName() + " connectionDetails " + m.size() + " " + m);
        System.out.println("tcSession " + DockerClientFactory.SESSION_ID);
    }
}
