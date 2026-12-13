package ev15h;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerAdded;
import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.CustomerRepository;
import com.tiffinbox.MealType;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.BDDMockito.given;
import static org.mockito.BDDMockito.willThrow;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;

import java.sql.SQLException;
import java.util.Arrays;
import java.util.List;
import java.util.stream.Collectors;

import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.aop.framework.Advised;
import org.springframework.aop.support.AopUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.cache.CacheManager;
import org.springframework.cache.annotation.EnableCaching;
import org.springframework.cache.concurrent.ConcurrentMapCacheManager;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.Sort;
import org.springframework.test.context.junit.jupiter.SpringJUnitConfig;

/**
 * Course 11 unit 15 (HARNESS, package ev15h, outside com.tiffinbox - S11.39; never in the anchor): the same four behaviours of
 * CustomerRepository through a Mockito mock and through the hand-written fake (FakeCustomers) - 9 test methods, the probe's
 * (probe3.S3pMockFakeTest, md5 fb1efc0f...) with EV15 lines and the proxy / cache manager printed. receipts.sh runs it on the
 * clean scratch copy and on three planted copies (harness/plants/*.diff): P1 swap, P2 no Sort, P3 no @CacheEvict.
 */
class MockFakeTest {

    static final ApplicationEventPublisher EVENTS = e -> { };

    // ---- T1: add stores the customer as given
    @Test
    void t1MockVerifyAny() throws Exception {
        var customers = mock(CustomerEntityRepository.class);
        var events = mock(ApplicationEventPublisher.class);
        new CustomerRepository(customers, events).add(new Customer("Asha", 2, 120, "VEG"));
        verify(customers).save(any());
        verify(events).publishEvent(any(CustomerAdded.class));
        System.out.println("EV15 T1 mock verify(save(any())) GREEN");
    }

    @Test
    void t1MockCaptor() throws Exception {
        var customers = mock(CustomerEntityRepository.class);
        new CustomerRepository(customers, EVENTS).add(new Customer("Asha", 2, 120, "VEG"));
        var saved = ArgumentCaptor.forClass(CustomerEntity.class);
        verify(customers).save(saved.capture());
        assertThat(saved.getValue().getMealsPerDay()).as("T1 captor mealsPerDay").isEqualTo(2);
        assertThat(saved.getValue().getPricePerMeal()).as("T1 captor pricePerMeal").isEqualTo(120);
        System.out.println("EV15 T1 mock ArgumentCaptor GREEN");
    }

    @Test
    void t1Fake() throws Exception {
        var repo = new CustomerRepository(FakeCustomers.create(), EVENTS);
        repo.add(new Customer("Asha", 2, 120, "VEG"));
        assertThat(repo.findByName("Asha")).as("T1 fake read back").contains(new Customer("Asha", 2, 120, "VEG"));
        System.out.println("EV15 T1 fake read-back GREEN");
    }

    // ---- T2: every customer, by name
    @Test
    void t2MockSortedStub() throws Exception {
        var customers = mock(CustomerEntityRepository.class);
        given(customers.findAll(Sort.by("name"))).willReturn(List.of(new CustomerEntity("Meera", 1, 100, MealType.VEG), new CustomerEntity("Ravi", 2, 120, MealType.VEG)));
        System.out.println("EV15 T2 mock: findAll() with no Sort is not stubbed; it answers " + customers.findAll() + " (Mockito's default answer)");
        assertThat(new CustomerRepository(customers, EVENTS).findAll()).extracting(Customer::name).as("T2 mock").containsExactly("Meera", "Ravi");
        System.out.println("EV15 T2 mock, stub of findAll(Sort.by(\"name\")) only GREEN");
    }

    @Test
    void t2Fake() throws Exception {
        var repo = new CustomerRepository(FakeCustomers.create(), EVENTS);
        repo.add(new Customer("Meera", 1, 100, "VEG"));
        repo.add(new Customer("Ravi", 2, 120, "VEG"));
        assertThat(repo.findAll()).extracting(Customer::name).as("T2 fake").containsExactly("Meera", "Ravi");
        System.out.println("EV15 T2 fake GREEN");
    }

    // ---- T3: a taken name is refused with SQLState 23505
    @Test
    void t3Mock() throws Exception {
        var customers = mock(CustomerEntityRepository.class);
        willThrow(new DataIntegrityViolationException("dup", new SQLException("dup", "23505"))).given(customers).save(any());
        assertThatThrownBy(() -> new CustomerRepository(customers, EVENTS).add(new Customer("Ravi", 2, 120, "VEG")))
                .as("T3 mock").isInstanceOf(SQLException.class).extracting("SQLState").isEqualTo("23505");
        System.out.println("EV15 T3 mock GREEN");
    }

    @Test
    void t3Fake() throws Exception {
        var repo = new CustomerRepository(FakeCustomers.create(), EVENTS);
        repo.add(new Customer("Ravi", 2, 120, "VEG"));
        assertThatThrownBy(() -> repo.add(new Customer("Ravi", 1, 100, "VEG"))).as("T3 fake").isInstanceOf(SQLException.class).extracting("SQLState").isEqualTo("23505");
        System.out.println("EV15 T3 fake GREEN");
    }

    // ---- T4: a customer added appears in the next findAll - plain new (no proxy) vs a Spring context with caching
    @Test
    void t4PlainNewFake() throws Exception {
        var repo = new CustomerRepository(FakeCustomers.create(), EVENTS);
        System.out.println("EV15 T4 plain new: bean class " + repo.getClass().getName() + " · AOP proxy " + AopUtils.isAopProxy(repo));
        repo.findAll();
        repo.add(new Customer("Asha", 2, 120, "VEG"));
        assertThat(repo.findAll()).extracting(Customer::name).as("T4 plain new + fake").contains("Asha");
        System.out.println("EV15 T4 plain new + fake GREEN");
    }

    @Configuration
    @EnableCaching
    static class CachedWithFake {
        @Bean
        ConcurrentMapCacheManager cacheManager() {
            return new ConcurrentMapCacheManager("customers", "customer");
        }

        @Bean
        CustomerRepository customerRepository() {
            return new CustomerRepository(FakeCustomers.create(), EVENTS);
        }
    }

    @SpringJUnitConfig(CachedWithFake.class)
    @Nested
    class InAContext {
        @Autowired
        CustomerRepository repo;
        @Autowired
        CacheManager cacheManager;

        @Test
        void t4ContextFake() throws Exception {
            System.out.println("EV15 T4 context: bean class " + repo.getClass().getName() + " · AOP proxy " + AopUtils.isAopProxy(repo)
                    + " · CGLIB proxy " + AopUtils.isCglibProxy(repo) + " · target class " + AopUtils.getTargetClass(repo).getName());
            if (repo instanceof Advised advised) {
                System.out.println("EV15 T4 context: the proxy's advisors " + Arrays.stream(advised.getAdvisors())
                        .map(a -> a.getClass().getSimpleName() + "(" + a.getAdvice().getClass().getSimpleName() + ")").collect(Collectors.joining(", ")));
            }
            System.out.println("EV15 T4 context: cache manager " + cacheManager.getClass().getName() + " · caches " + cacheManager.getCacheNames());
            repo.findAll();
            repo.add(new Customer("Asha", 2, 120, "VEG"));
            assertThat(repo.findAll()).extracting(Customer::name).as("T4 context + fake").contains("Asha");
            System.out.println("EV15 T4 context + fake GREEN");
        }
    }
}
