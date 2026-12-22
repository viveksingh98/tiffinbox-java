package harness21;

import static org.assertj.core.api.Assertions.assertThat;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.CustomerRepository;
import com.tiffinbox.MealType;
import com.tiffinbox.web.TiffinBoxApp;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.util.List;
import jakarta.persistence.EntityManager;
import jakarta.persistence.PersistenceContext;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.cache.CacheManager;
import org.springframework.http.HttpHeaders;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.orm.jpa.JpaTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * HARNESS (Course 11, unit 21): the stale list over a real socket and TiffinBox's own security chain. The cache is Caffeine's "customers", one per
 * context; GET /api/v1/customers is ruled OWNER, so Asha signs in (HTTP Basic). Each test fills the cache, writes one way, and prints the
 * table's count beside the list's. It removes its row, empties the caches and asserts the table is as it found it.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
class StaleListTest {

    @LocalServerPort int port;
    @Autowired CustomerRepository repository;
    @Autowired CustomerEntityRepository entities;
    @Autowired CacheManager caches;
    @Autowired JdbcClient jdbc;
    @Autowired JpaTransactionManager transactions;
    @PersistenceContext EntityManager em;
    @Value("${tiffinbox.users.asha}") String asha;
    @Value("${tiffinbox.users.ravi}") String ravi;
    private final HttpClient http = HttpClient.newHttpClient();
    private int rowsAtStart;

    private HttpResponse<String> get(String user, String password) throws Exception {
        var r = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + "/api/v1/customers"));
        if (user != null) r.header(HttpHeaders.AUTHORIZATION, "Basic " + HttpHeaders.encodeBasicAuth(user, password, null));
        return http.send(r.build(), HttpResponse.BodyHandlers.ofString());
    }

    private List<JsonNode> list() throws Exception {
        var a = get("Asha", asha);
        assertThat(a.statusCode()).isEqualTo(200);
        return JsonMapper.shared().readTree(a.body()).valueStream().toList();
    }

    private int rows() {
        return jdbc.sql("SELECT COUNT(*) FROM customer").query(Integer.class).single();
    }

    private static boolean holds(List<JsonNode> list) {
        return list.stream().anyMatch(c -> c.get("name").asString().equals("Zoya"));
    }

    interface Write { void run() throws Exception; }

    private boolean listedAfter(String label, Write write) throws Exception {
        List<JsonNode> before = list();                                          // fills Caffeine's "customers" in this context
        int rowsBefore = rows();
        write.run();
        List<JsonNode> after = list();
        System.out.println("STALE21 " + label + ": table " + rowsBefore + " -> " + rows() + " · GET /api/v1/customers (Asha, OWNER) "
                + before.size() + " -> " + after.size() + " · Zoya in it: " + holds(after));
        assertThat(rows()).isEqualTo(rowsBefore + 1);
        return holds(after);
    }

    @BeforeEach
    void remember() {
        caches.getCacheNames().forEach(n -> caches.getCache(n).clear());
        rowsAtStart = rows();
    }

    @AfterEach
    void leaveItAsItWas() {
        entities.findByName("Zoya").ifPresent(entities::delete);
        caches.getCacheNames().forEach(n -> caches.getCache(n).clear());
        assertThat(rows()).isEqualTo(rowsAtStart);
    }

    @Test
    void whoMayReadTheList() throws Exception {
        int a = get("Asha", asha).statusCode(), r = get("Ravi", ravi).statusCode(), n = get(null, null).statusCode();
        System.out.println("STALE21 who: Asha (OWNER) " + a + " · Ravi (a customer) " + r + " · nobody " + n);
        assertThat(List.of(a, r, n)).containsExactly(200, 403, 401);
    }

    @Test
    void aroundByTheEntityRepository() throws Exception {
        assertThat(listedAfter("around, CustomerEntityRepository.save", () -> entities.save(new CustomerEntity("Zoya", 1, 100, MealType.VEG)))).isFalse();
    }

    @Test
    void throughCustomerRepository() throws Exception {
        assertThat(listedAfter("through, CustomerRepository.add", () -> repository.add(new Customer("Zoya", 1, 100, "VEG")))).isTrue();
    }

    @Test
    void aroundByJdbc() throws Exception {
        assertThat(listedAfter("around, JdbcClient INSERT", () -> jdbc.sql(
                "INSERT INTO customer (name, meals_per_day, price_per_meal, meal_type) VALUES ('Zoya', 1, 100, 'VEG')").update())).isFalse();
    }

    @Test
    void aroundByTheEntityManager() throws Exception {
        assertThat(listedAfter("around, EntityManager.persist", () -> new TransactionTemplate(transactions).executeWithoutResult(
                s -> em.persist(new CustomerEntity("Zoya", 1, 100, MealType.VEG))))).isFalse();
    }

    @Test
    void aroundByAChangedEntity() throws Exception {
        repository.add(new Customer("Zoya", 1, 100, "VEG"));
        int before = meals(list());
        new TransactionTemplate(transactions).executeWithoutResult(t -> entities.findByName("Zoya").orElseThrow().setMealsPerDay(3));
        int table = jdbc.sql("SELECT meals_per_day FROM customer WHERE name = 'Zoya'").query(Integer.class).single();
        int after = meals(list());
        System.out.println("STALE21 around, an entity changed in a transaction (no write method called): table meals " + table + " · the list says " + before + " -> " + after);
        assertThat(table).isEqualTo(3);
        assertThat(after).isEqualTo(1);
    }

    private static int meals(List<JsonNode> list) {
        return list.stream().filter(c -> c.get("name").asString().equals("Zoya")).findFirst().orElseThrow().get("mealsPerDay").asInt();
    }
}
