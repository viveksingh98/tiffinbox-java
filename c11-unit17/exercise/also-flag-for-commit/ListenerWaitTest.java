package ev17x;

import static org.awaitility.Awaitility.await;

import java.time.Duration;
import java.util.concurrent.atomic.AtomicInteger;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerAdded;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.CustomerRepository;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.test.context.transaction.TestTransaction;
import org.springframework.test.context.event.ApplicationEvents;
import org.springframework.test.context.event.RecordApplicationEvents;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalApplicationListener;

/**
 * Course 11, unit 17 - the exercise: "This test waits for the listener, and the listener never hears the event. Fix the test, not the wait."
 * The test's own after-commit listener counts CustomerAdded; add publishes it inside add's transaction.
 */
@SpringBootTest(classes = com.tiffinbox.web.TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
@RecordApplicationEvents
class ListenerWaitTest {

    static final String NAME = "Ev17x " + ListenerWaitTest.class.getPackageName().replaceFirst("^ev17x\\.?", "");
    static final AtomicInteger HEARD = new AtomicInteger();
    static final TransactionalApplicationListener<?> TESTS_LISTENER = TransactionalApplicationListener.forPayload(
            TransactionPhase.AFTER_COMMIT, (Object payload) -> { if (payload instanceof CustomerAdded) HEARD.incrementAndGet(); });

    @Autowired CustomerRepository repo;
    @Autowired CustomerEntityRepository rows;
    @Autowired ApplicationEvents events;

    @BeforeAll static void listen(@Autowired ConfigurableApplicationContext context) { context.addApplicationListener(TESTS_LISTENER); }
    @AfterAll static void stopListening(@Autowired ConfigurableApplicationContext context) { context.removeApplicationListener(TESTS_LISTENER); }

    @Test
    @Transactional
    void theListenerHearsTheNewCustomer() throws Exception {
        int start = HEARD.get();
        repo.add(new Customer(NAME, 1, 100, "VEG"));
        System.out.println("EV17X " + NAME + ": recorded " + events.stream(CustomerAdded.class).count() + " · heard since this test began " + (HEARD.get() - start));
        TestTransaction.flagForCommit();
        TestTransaction.end();
        try {
            await().atMost(Duration.ofSeconds(1)).until(() -> HEARD.get() - start == 1);
        } finally {
            rows.findByName(NAME).ifPresent(rows::delete);
        }
    }
}
