package ev16h;

import static ev16h.Lines.field;
import static ev16h.Lines.keys;
import static ev16h.Lines.row;
import static ev16h.Lines.say;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withException;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withStatus;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withSuccess;

import java.net.SocketTimeoutException;

import com.tiffinbox.client.api.ApiApi;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.SpringBootConfiguration;
import org.springframework.boot.restclient.test.autoconfigure.RestClientTest;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.support.RestClientAdapter;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;

/**
 * Course 11 unit 16 harness (package ev16h, outside com.tiffinbox - S11.39). The FIX for tiffinbox-client's layout: the module has no
 * @SpringBootConfiguration, so this test nests one and @Imports the reader (L3). Then the mock server's rows M1..M6 and what it saw.
 */
@RestClientTest(MockServerTest.CustomerReader.class)
class MockServerTest {

    static final String RAVI = "{\"name\":\"Ravi\",\"mealsPerDay\":2,\"pricePerMeal\":120,\"mealType\":\"VEG\"}";
    static final String URL = "http://tiffinbox.test/api/v1/customers/";

    /** The slice's configuration: no component scan; the reader is imported by name. */
    @SpringBootConfiguration
    @Import(CustomerReader.class)
    static class Config {
    }

    /** Course 9 unit 10's generated ApiApi, over the RestClient that @RestClientTest's builder makes. */
    @Component
    static class CustomerReader {
        final ApiApi api;
        final RestClient client;

        CustomerReader(RestClient.Builder builder) {
            this.client = builder.baseUrl("http://tiffinbox.test").build();
            this.api = HttpServiceProxyFactory.builderFor(RestClientAdapter.create(client)).build().createClient(ApiApi.class);
        }
    }

    @Autowired
    CustomerReader reader;

    @Autowired
    MockRestServiceServer server;

    @Test
    void theMockServer() {
        say("L3 the fix: a nested @SpringBootConfiguration with @Import(CustomerReader.class) - the context started, reader present " + (reader != null)
                + " · ApiApi from " + ApiApi.class.getProtectionDomain().getCodeSource().getLocation().getPath().replaceAll(".*/tiffinbox-client/", "tiffinbox-client/"));
        say("M0 the mock server's request factory in the reader's RestClient: " + field(reader.client, "clientRequestFactory").getClass().getName());
        server.expect(requestTo(URL + "Ravi")).andExpect(method(HttpMethod.GET))
                .andExpect(req -> say("M journal the mock server saw GET " + req.getURI() + " as " + req.getClass().getName() + " · " + keys(req.getHeaders().asMultiValueMap())))
                .andRespond(withSuccess(RAVI, MediaType.APPLICATION_JSON));
        row("M1 the mock server, the expected request", () -> {
            var a = reader.api.one("Ravi");
            say("M1 the mock server, the expected request :: answer " + a.getStatusCode().value() + " " + a.getBody().getName());
        });
        server.verify();
        server.reset();
        server.expect(requestTo(URL + "Ravi")).andRespond(withSuccess(RAVI, MediaType.APPLICATION_JSON));
        row("M2 the mock server, an unexpected request (Meera asked, Ravi expected)", () -> reader.api.one("Meera"));
        server.reset();
        server.expect(requestTo(URL + "Ravi")).andRespond(withSuccess(RAVI, MediaType.APPLICATION_JSON));
        row("M3 the mock server, verify() with the expected request never sent", () -> server.verify());
        server.reset();
        server.expect(requestTo(URL + "Ravi")).andRespond(withStatus(HttpStatus.SERVICE_UNAVAILABLE));
        row("M4 the mock server answers 503", () -> reader.api.one("Ravi"));
        server.reset();
        server.expect(requestTo(URL + "Ravi")).andRespond(withSuccess("{\"name\":\"Ravi\",", MediaType.APPLICATION_JSON));
        row("M5 the mock server answers a malformed body", () -> reader.api.one("Ravi"));
        server.reset();
        server.expect(requestTo(URL + "Ravi")).andRespond(withException(new SocketTimeoutException("simulated by the test")));
        row("M6 the mock server, withException(new SocketTimeoutException(\"simulated by the test\"))", () -> reader.api.one("Ravi"));
        server.reset();
    }
}
