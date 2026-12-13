package ev16x;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withException;

import java.io.IOException;
import java.net.InetSocketAddress;
import java.net.SocketTimeoutException;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

import com.sun.net.httpserver.HttpServer;
import com.tiffinbox.client.api.ApiApi;
import org.assertj.core.api.ThrowableAssert.ThrowingCallable;
import org.junit.jupiter.api.Test;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.support.RestClientAdapter;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;

/** Course 11 unit 16's exercise: the SAME check runs on the mock server and on the loopback server. Change only checkTheFailure. */
class TransportFailureTest {

    /** The one place to change. */
    static void checkTheFailure(ThrowingCallable call) {
        assertThatThrownBy(call).hasCauseExactlyInstanceOf(java.net.http.HttpTimeoutException.class);
    }

    static ApiApi api(RestClient client) {
        return HttpServiceProxyFactory.builderFor(RestClientAdapter.create(client)).build().createClient(ApiApi.class);
    }

    @Test
    void onTheMockServer() {
        RestClient.Builder builder = RestClient.builder().baseUrl("http://tiffinbox.test");
        MockRestServiceServer server = MockRestServiceServer.bindTo(builder).build();
        server.expect(requestTo("http://tiffinbox.test/api/v1/customers/Ravi"))
                .andRespond(withException(new SocketTimeoutException("simulated by the test")));
        ApiApi customers = api(builder.build());
        checkTheFailure(() -> customers.one("Ravi"));
    }

    @Test
    void onTheLoopbackServer() throws IOException {
        HttpServer http = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        http.createContext("/api/v1/customers/", ex -> {
            try {
                Thread.sleep(2000L);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
            byte[] b = "{\"name\":\"Ravi\"}".getBytes(StandardCharsets.UTF_8);
            ex.sendResponseHeaders(200, b.length);
            ex.getResponseBody().write(b);
            ex.close();
        });
        http.start();
        try {
            var factory = new JdkClientHttpRequestFactory();
            factory.setReadTimeout(Duration.ofMillis(500));
            ApiApi customers = api(RestClient.builder().baseUrl("http://127.0.0.1:" + http.getAddress().getPort()).requestFactory(factory).build());
            checkTheFailure(() -> customers.one("Ravi"));
        } finally {
            http.stop(0);
        }
    }
}
