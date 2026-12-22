package harness20;

import static org.junit.jupiter.api.Assertions.assertEquals;

import au.com.dius.pact.consumer.MockServer;
import au.com.dius.pact.consumer.dsl.PactDslJsonBody;
import au.com.dius.pact.consumer.dsl.PactDslWithProvider;
import au.com.dius.pact.consumer.junit5.PactConsumerTest;
import au.com.dius.pact.consumer.junit5.PactTestFor;
import au.com.dius.pact.core.model.V4Pact;
import au.com.dius.pact.core.model.annotations.Pact;
import com.tiffinbox.client.api.ApiApi;
import com.tiffinbox.client.model.Customer;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.support.RestClientAdapter;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;

/**
 * Course 11, unit 20: the client writes the contract. Its generated interface (Course 9, unit 10) calls Pact's mock server, a real socket
 * on a free port; when the test passes, Pact writes the interaction to target/pacts/tiffinbox-client-tiffinbox.json.
 */
@PactConsumerTest
@PactTestFor(providerName = "tiffinbox")
class CustomerPactTest {

    @Pact(provider = "tiffinbox", consumer = "tiffinbox-client")
    V4Pact ravi(PactDslWithProvider pact) {
        return pact.given("Ravi exists")
                .uponReceiving("a read of Ravi's record")
                .path("/api/v1/customers/Ravi").method("GET")
                .willRespondWith().status(200)
                .headers(Map.of("Content-Type", "application/json"))
                .body(new PactDslJsonBody()
                        .stringValue("name", "Ravi")
                        .integerType("mealsPerDay", 2)
                        .integerType("pricePerMeal", 120)
                        .stringType("mealType", "VEG"))
                .toPact(V4Pact.class);
    }

    @Test
    void readsRavi(MockServer pact) {
        RestClient http = RestClient.create(pact.getUrl());
        ApiApi tiffinbox = HttpServiceProxyFactory.builderFor(RestClientAdapter.create(http)).build().createClient(ApiApi.class);

        Customer ravi = tiffinbox.one("Ravi").getBody();

        assertEquals("Ravi", ravi.getName());
        assertEquals(2, ravi.getMealsPerDay());
        assertEquals(120, ravi.getPricePerMeal());
        assertEquals("VEG", ravi.getMealType());
    }
}
