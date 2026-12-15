package com.tiffinbox.web;

import static com.tiffinbox.web.CustomerBuilder.aCustomer;
import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.CustomerRepository;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.cache.CacheManager;
import org.springframework.mock.web.MockHttpServletResponse;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * Course 9, unit 14: the customer list (GET /api/v1/customers) checked through MockMvc over the whole application on H2 in memory: the
 * full list, ?fields=name, ?fields=mealType,name (the members in the record's order), an unknown field and an unknown parameter refused.
 *
 * <p>Course 11, unit 22 (2026-12-15): the three list tests no longer read the seed. Each makes two customers of its own with
 * {@link CustomerBuilder}, under a name prefix no other test uses, adds them through {@link CustomerRepository} (its cache eviction
 * empties this context's list), finds them in the answer by that prefix and removes them afterwards. Rows that other classes commit
 * to the shared database may be in the list or not; this test no longer asks about them. The database is still shared by the suite's
 * contexts, and their cached lists can still be stale: what changed is that this test reads only what it wrote.
 */
@TiffinBoxSpringTest
class CustomerFieldsTest {

    @Autowired WebApplicationContext ctx;
    @Autowired CustomerRepository repository;
    @Autowired CustomerEntityRepository entities;
    @Autowired CacheManager caches;

    private static final JsonMapper JSON = JsonMapper.builder().build();

    private final String mine = "zf" + UUID.randomUUID().toString().substring(0, 6);
    private Customer first;
    private Customer other;

    @BeforeEach
    void makeMyOwnRows() throws Exception {
        first = aCustomer().named(mine + "-a").mealsPerDay(2).pricePerMeal(120).mealType("VEG").build();
        other = aCustomer().named(mine + "-b").mealsPerDay(1).pricePerMeal(150).mealType("NON_VEG").build();
        repository.add(first);
        repository.add(other);
    }

    @AfterEach
    void removeMyOwnRows() {
        for (Customer c : List.of(first, other)) entities.findByName(c.name()).ifPresent(entities::delete);
        caches.getCacheNames().forEach(n -> caches.getCache(n).clear());
    }

    private MockHttpServletResponse ask(String query) throws Exception {
        MockMvc mvc = MockMvcBuilders.webAppContextSetup(ctx).build();
        MockHttpServletResponse a = mvc.perform(get("/api/v1/customers" + query)).andReturn().getResponse();
        System.out.println("CustomerFieldsTest: GET /api/v1/customers" + query + " -> " + a.getStatus());
        return a;
    }

    private static String text(MockHttpServletResponse a) throws Exception {
        return a.getContentAsString(StandardCharsets.UTF_8);
    }

    /** My two rows, in the list's order, exactly as expected; every element of the list holds exactly these members. */
    private void mineAre(MockHttpServletResponse a, String expected, String... members) throws Exception {
        assertThat(a.getStatus()).isEqualTo(200);
        assertThat(a.getContentType()).isEqualTo("application/json");
        List<JsonNode> own = new ArrayList<>();
        for (JsonNode o : JSON.readTree(text(a))) {
            assertThat(o.propertyNames()).containsExactly(members);
            if (o.get("name").asString().startsWith(mine)) own.add(o);
        }
        assertThat(JSON.writeValueAsString(own)).isEqualTo(expected.replace("MINE", mine));
    }

    private void refused(String query, String type) throws Exception {
        MockHttpServletResponse a = ask(query);
        assertThat(a.getStatus()).isEqualTo(400);
        assertThat(a.getContentType()).isEqualTo("application/problem+json");
        JsonNode p = JSON.readTree(text(a));
        assertThat(p.get("type").asString()).isEqualTo("tag:tiffinbox.example,2026:" + type);
    }

    @Test
    void theFullListHoldsEveryField() throws Exception {
        mineAre(ask(""), "[{\"name\":\"MINE-a\",\"mealsPerDay\":2,\"pricePerMeal\":120,\"mealType\":\"VEG\"},"
                + "{\"name\":\"MINE-b\",\"mealsPerDay\":1,\"pricePerMeal\":150,\"mealType\":\"NON_VEG\"}]",
                "name", "mealsPerDay", "pricePerMeal", "mealType");
    }

    @Test
    void namesOnly() throws Exception {
        mineAre(ask("?fields=name"), "[{\"name\":\"MINE-a\"},{\"name\":\"MINE-b\"}]", "name");
    }

    @Test
    void namesAndMealTypes() throws Exception {
        mineAre(ask("?fields=mealType,name"), "[{\"name\":\"MINE-a\",\"mealType\":\"VEG\"},{\"name\":\"MINE-b\",\"mealType\":\"NON_VEG\"}]",
                "name", "mealType");
    }

    @Test
    void anUnknownFieldIsRefused() throws Exception {
        refused("?fields=nickname", "field-unknown");
    }

    @Test
    void anUnknownParameterIsRefused() throws Exception {
        refused("?colour=red", "parameter-unknown");
    }
}
