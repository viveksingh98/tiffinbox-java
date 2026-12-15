package harness23;

import java.util.concurrent.CountDownLatch;
import org.junit.jupiter.api.extension.AfterTestExecutionCallback;
import org.junit.jupiter.api.extension.BeforeTestExecutionCallback;
import org.junit.jupiter.api.extension.ExtensionContext;

/**
 * THE HOLD — a test-harness gate, Course 11 unit 23 (2026-12-15; ORCHESTRATOR RULING 17). Not TiffinBox code: package harness23, no bean,
 * loaded only through JUnit's extension auto-detection (switched on per run with -Djunit.jupiter.extensions.autodetection.enabled=true) and
 * inert unless -Dharness23.hold=N (a lower bound, in the JVM's nano clock, longer than the planted test's sleep). Run with ONE carrier
 * for virtual threads (-Djdk.virtualThreadScheduler.parallelism=1 -Djdk.virtualThreadScheduler.maxPoolSize=1): before the test body, the
 * gate starts a virtual thread that occupies that carrier, spinning, for at least the bound. The kitchen's cooks are virtual threads, so
 * no cook can take an order while the gate is held: the planted count is read while the work is provably unfinished (red by
 * construction); close() waits for the cooks, so a test that closes the rail waits the hold out and then counts every order.
 * After the body it prints whether the gate was still held when the body ended.
 */
public class HoldTheCooks implements BeforeTestExecutionCallback, AfterTestExecutionCallback {

    static final long BOUND = Long.getLong("harness23.hold", 0);
    static volatile boolean held;

    @Override
    public void beforeTestExecution(ExtensionContext context) throws Exception {
        if (BOUND <= 0) return;
        CountDownLatch on = new CountDownLatch(1);
        held = true;
        Thread.ofVirtual().start(() -> {
            long end = System.nanoTime() + BOUND * 1_000_000L;
            on.countDown();
            while (System.nanoTime() < end) Thread.onSpinWait();
            held = false;
        });
        on.await();
        System.out.println("HOLD23 gate on: the cooks are held (one carrier, the bound longer than the planted sleep)");
    }

    @Override
    public void afterTestExecution(ExtensionContext context) {
        if (BOUND <= 0) return;
        System.out.println("HOLD23 " + context.getRequiredTestMethod().getName() + ": the gate still held when the body ended: " + (held ? "yes" : "no"));
    }
}
