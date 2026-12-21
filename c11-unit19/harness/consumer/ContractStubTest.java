package com.tiffinbox.client;

import static org.junit.jupiter.api.Assertions.assertEquals;

import com.tiffinbox.client.api.ApiApi;
import com.tiffinbox.client.model.Customer;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.ResponseEntity;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.support.RestClientAdapter;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;
import sh.stubborn.contract.stubrunner.StubsMode;
import sh.stubborn.contract.stubrunner.spring.AutoConfigureStubRunner;
import sh.stubborn.contract.stubrunner.spring.StubRunnerPort;
import slice.StubRunnerSlice;

/**
 * Course 11, unit 19 (harness only, never in the anchor): the consumer's side as declared. Stub Runner would start the producer's stubs
 * (tiffinbox-web's -stubs jar, from the local repository: StubsMode.LOCAL) on a free port, and the generated interface of Course 9's
 * client module would call it. On this tree's Spring Boot 4.1.4 the context does not start (the receipt's capture).
 */
@SpringBootTest(classes = StubRunnerSlice.class, webEnvironment = SpringBootTest.WebEnvironment.NONE)
@AutoConfigureStubRunner(ids = "com.tiffinbox:tiffinbox-web:1.0.0:stubs", stubsMode = StubsMode.LOCAL)
class ContractStubTest {

    @StubRunnerPort("tiffinbox-web")
    int port;

    @Test
    void readsRaviFromTheProducersStub() {
        RestClient rc = RestClient.builder().baseUrl("http://127.0.0.1:" + port).build();
        ApiApi api = HttpServiceProxyFactory.builderFor(RestClientAdapter.create(rc)).build().createClient(ApiApi.class);
        ResponseEntity<Customer> a = api.one("Ravi");
        assertEquals(200, a.getStatusCode().value());
        assertEquals("Ravi", a.getBody().getName());
        assertEquals(2, a.getBody().getMealsPerDay());
        assertEquals(120, a.getBody().getPricePerMeal());
        assertEquals("VEG", a.getBody().getMealType());
    }
}
