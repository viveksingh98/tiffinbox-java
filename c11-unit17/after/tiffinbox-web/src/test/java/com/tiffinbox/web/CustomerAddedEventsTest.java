package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicReference;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerAdded;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.CustomerRepository;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.context.support.AbstractApplicationContext;
import org.springframework.test.context.event.ApplicationEvents;
import org.springframework.test.context.event.RecordApplicationEvents;
import org.springframework.test.context.transaction.AfterTransaction;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalApplicationListener;
import org.springframework.transaction.event.TransactionalEventListener;

/**
 * Course 11, unit 17 (2026-12-14): an event that is recorded is not yet an event that was heard.
 *
 * <p>CustomerRepository's add publishes CustomerAdded inside its own transaction, and CustomerFeed hears it with
 * {@code @TransactionalEventListener} - after the commit, that annotation's default phase. Two things are counted here, one publish
 * per test: what {@code @RecordApplicationEvents} recorded (every event published while the test ran) and what an after-commit
 * listener heard since the test began. The listener is the test's own, added to the shared context in {@code @BeforeAll} and
 * removed in {@code @AfterAll} - not a bean and not a configuration, so no scan finds it and the context keeps the suite's shared
 * key. Its phase is AFTER_COMMIT, the same as CustomerFeed's.
 *
 * <p>The committed test: add commits before it returns, and the listener has heard it by then, on the test's own thread - so the
 * test asserts it with no wait. The transactional test: the test's own transaction holds add's, nothing commits
 * while the test runs, so the event is recorded and the listener has heard nothing; after the test's rollback it still heard
 * nothing. Neither test waits out a limit. The committed test writes a customer to the shared database, so it removes it and checks
 * the count is back.
 *
 * <p>Course 11, unit 17, evidence touch after RED #236 (2026-12-14): the transactional test's wait that ended at its limit on every
 * run is replaced by the assert above; the committed test's wait by a plain assert (measured: heard 1 when add returns).
 */
@TiffinBoxSpringTest
@RecordApplicationEvents
class CustomerAddedEventsTest {

    private static final String COMMITTED = "Events Committed";
    private static final String IN_TEST_TRANSACTION = "Events Rolled Back";

    private static final AtomicInteger HEARD = new AtomicInteger();
    private static final AtomicReference<Thread> HEARD_ON = new AtomicReference<>();
    private static final TransactionalApplicationListener<?> TESTS_LISTENER =
            TransactionalApplicationListener.forPayload(TransactionPhase.AFTER_COMMIT, (Object payload) -> {
                if (payload instanceof CustomerAdded) {
                    HEARD_ON.set(Thread.currentThread());
                    HEARD.incrementAndGet();
                }
            });

    @Autowired
    CustomerRepository repo;

    @Autowired
    CustomerEntityRepository rows;

    @Autowired
    ApplicationEvents events;

    private int heardAtStart;

    @BeforeAll
    static void listen(@Autowired ConfigurableApplicationContext context) throws Exception {
        context.addApplicationListener(TESTS_LISTENER);
        System.out.println("U17 EVENTS the test's listener's phase " + TESTS_LISTENER.getTransactionPhase()
                + " · @TransactionalEventListener's default phase "
                + TransactionalEventListener.class.getMethod("phase").getDefaultValue());
    }

    @AfterAll
    static void stopListening(@Autowired ConfigurableApplicationContext context) {
        context.removeApplicationListener(TESTS_LISTENER);
        long left = ((AbstractApplicationContext) context).getApplicationListeners().stream().filter(l -> l == TESTS_LISTENER).count();
        System.out.println("U17 EVENTS the test's listener left in the shared context: " + left);
        assertThat(left).isZero();
    }

    @BeforeEach
    void startCounting() {
        heardAtStart = HEARD.get();
    }

    private int heardSinceThisTestBegan() {
        return HEARD.get() - heardAtStart;
    }

    @Test
    void theCommittedAddIsHeard() throws Exception {
        long rowsBefore = rows.count();
        try {
            repo.add(new Customer(COMMITTED, 1, 100, "VEG"));
            System.out.println("U17 EVENTS the committed test: recorded " + events.stream(CustomerAdded.class).count()
                    + " · heard since this test began " + heardSinceThisTestBegan());
            System.out.println("U17 EVENTS the committed test: the test's listener ran on the test's own thread, before add returned: "
                    + (HEARD_ON.get() == Thread.currentThread()));
            assertThat(events.stream(CustomerAdded.class).count()).isEqualTo(1);
            assertThat(heardSinceThisTestBegan()).isEqualTo(1);
        } finally {
            rows.findByName(COMMITTED).ifPresent(rows::delete);
        }
        boolean back = rows.count() == rowsBefore && rows.findByName(COMMITTED).isEmpty();
        System.out.println("U17 EVENTS the committed test's cleanup: its customer removed, the customer count back to before the test: " + back);
        assertThat(back).isTrue();
    }

    @Test
    @Transactional
    void insideATransactionalTestTheListenerNeverHears() throws Exception {
        repo.add(new Customer(IN_TEST_TRANSACTION, 1, 100, "VEG"));
        System.out.println("U17 EVENTS the transactional test: recorded " + events.stream(CustomerAdded.class).count()
                + " · heard since this test began " + heardSinceThisTestBegan());
        assertThat(events.stream(CustomerAdded.class).count()).isEqualTo(1);
        assertThat(heardSinceThisTestBegan()).isZero();
    }

    @AfterTransaction
    void afterTheTestsRollback() throws Exception {
        System.out.println("U17 EVENTS the transactional test, after the test's rollback: heard since this test began "
                + heardSinceThisTestBegan() + " · its customer in the database " + rows.findByName(IN_TEST_TRANSACTION).isPresent());
        assertThat(heardSinceThisTestBegan()).isZero();
    }
}
