package probe03;

import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

import com.tiffinbox.client.api.ApiApi;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.SpringBootConfiguration;
import org.springframework.boot.restclient.test.autoconfigure.RestClientTest;
import org.springframework.context.annotation.Bean;
import org.springframework.http.MediaType;
import org.springframework.test.context.ContextConfiguration;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.support.RestClientAdapter;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;

/** HARNESS (Course 11 unit 03; the S1 probe's class, moved OUTSIDE com.tiffinbox - its nested configuration is a @Configuration, S11.21):
 *  @RestClientTest on the generated client TiffinBox owns (tiffinbox-client's ApiApi), the slice's MockRestServiceServer bound to its builder. */
@RestClientTest
@ContextConfiguration(classes = ProbeRestClientTest.Config.class)
class ProbeRestClientTest {

    @SpringBootConfiguration
    static class Config {
        @Bean ApiApi api(RestClient.Builder builder) {
            return HttpServiceProxyFactory.builderFor(RestClientAdapter.create(builder.baseUrl("http://tiffinbox.test").build()))
                    .build().createClient(ApiApi.class);
        }
    }

    @Autowired ApiApi api;
    @Autowired MockRestServiceServer server;

    @Test
    void readsRaviThroughTheBoundServer() {
        server.expect(requestTo("http://tiffinbox.test/api/v1/customers/Ravi"))
              .andRespond(withSuccess("{\"name\":\"Ravi\",\"mealsPerDay\":2,\"pricePerMeal\":120,\"mealType\":\"VEG\"}", MediaType.APPLICATION_JSON));
        var answer = api.one("Ravi");
        server.verify();
        System.out.println("U03 RESTCLIENT one(\"Ravi\") through MockRestServiceServer -> " + answer.getStatusCode().value() + " " + answer.getBody().getName() + " · server.verify() passed");
    }
}
