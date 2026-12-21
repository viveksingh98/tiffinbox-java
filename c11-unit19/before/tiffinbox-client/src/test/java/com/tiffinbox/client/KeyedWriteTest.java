package com.tiffinbox.client;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.header;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.method;
import static org.springframework.test.web.client.match.MockRestRequestMatchers.requestTo;
import static org.springframework.test.web.client.response.MockRestResponseCreators.withCreatedEntity;

import com.tiffinbox.client.api.ApiApi;
import java.net.URI;
import java.util.Map;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.test.web.client.MockRestServiceServer;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.support.RestClientAdapter;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;

/**
 * Course 9, unit 25: the generated pause call, now that the contract names its header - add1(name, days, key) sends the key it is given
 * as the Idempotency-Key header, byte for byte. Bound to Spring's MockRestServiceServer (no server, no Boot context). The key here is
 * QUOTED, as the caller must write it (one String between double quotes). What this does NOT catch: the real server's replay of a
 * second request under the same key, and the real wire - the unit's receipts send those.
 */
class KeyedWriteTest {

    /** The header's name: this module has no constant for it (the filter's lives in tiffinbox-web), so it is written once, here. */
    static final String KEY_HEADER = "Idempotency-Key";
    static final String QUOTED_KEY = "\"pause-for-meera-1\"";
    static final String PAUSE = "{\"id\":1,\"customer\":\"Meera\",\"days\":1}";

    @Test
    void theRegeneratedPauseCallSendsTheQuotedKey() throws Exception {
        RestClient.Builder builder = RestClient.builder().baseUrl("http://tiffinbox.test");
        MockRestServiceServer server = MockRestServiceServer.bindTo(builder).build();
        RestClient restClient = builder.build();
        ApiApi api = HttpServiceProxyFactory.builderFor(RestClientAdapter.create(restClient)).build().createClient(ApiApi.class);
        server.expect(requestTo("http://tiffinbox.test/api/v1/customers/Meera/pauses?days=1"))
              .andExpect(method(HttpMethod.POST))
              .andExpect(header(KEY_HEADER, QUOTED_KEY))
              .andRespond(withCreatedEntity(URI.create("http://tiffinbox.test/api/v1/customers/Meera/pauses/1"))
                      .contentType(MediaType.APPLICATION_JSON).body(PAUSE));

        ResponseEntity<Map<String, Object>> answer = api.add1("Meera", 1, QUOTED_KEY);

        server.verify();
        assertEquals(201, answer.getStatusCode().value());
        assertEquals("/api/v1/customers/Meera/pauses/1", answer.getHeaders().getLocation().getPath());
        System.out.println("CLIENT keyed interface " + ApiApi.class.getName() + " factory "
                + TiffinBoxClientTest.field(restClient, "clientRequestFactory").getClass().getName()
                + " · add1(Meera, 1, <the quoted key>) -> " + answer.getStatusCode().value() + " · verify() passed");
    }
}
