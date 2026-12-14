package ev17h;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.Arrays;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.context.support.AbstractApplicationContext;
import org.springframework.data.auditing.DateTimeProvider;
import org.springframework.transaction.event.TransactionalApplicationListener;

/** EV17 harness (scratch only): runs AFTER the anchor's events class on the same key; what TiffinBoxApp's context holds of unit 17's classes. */
@SpringBootTest(classes = com.tiffinbox.web.TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
class Ev17hScanCheckTest {
    @Autowired ConfigurableApplicationContext ctx;
    @Test void noUnitSeventeenClassInTheAppsContext() {
        long u17beans = Arrays.stream(ctx.getBeanDefinitionNames()).map(n -> ctx.getBeanFactory().getType(n)).filter(t -> t != null)
                .filter(t -> t.getName().contains("FixedClock") || t.getName().contains("CustomerAddedEvents")).count();
        int providers = ctx.getBeanNamesForType(DateTimeProvider.class).length;
        java.util.List<String> afterCommit = ((AbstractApplicationContext) ctx).getApplicationListeners().stream()
                .filter(l -> l instanceof TransactionalApplicationListener<?>)
                .map(l -> ((TransactionalApplicationListener<?>) l).getTransactionPhase() + " " + (((TransactionalApplicationListener<?>) l).getListenerId().isEmpty() ? "<a listener with no id: " + l.getClass().getSimpleName() + ">" : ((TransactionalApplicationListener<?>) l).getListenerId()))
                .sorted().toList();
        long txListeners = afterCommit.stream().filter(x -> x.contains("<a listener with no id")).count();
        System.out.println("EVSCAN scan: beans of a unit-17 class in TiffinBoxApp's context " + u17beans + " · DateTimeProvider beans " + providers
                + " · listeners with no id (the test's listener) left in the shared context " + txListeners);
        System.out.println("EVSCAN transactional listeners in TiffinBoxApp's context: " + afterCommit);
        assertThat(u17beans + providers + txListeners).isZero();
    }
}
