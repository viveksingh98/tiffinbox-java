package com.tiffinbox.client;

import com.tiffinbox.client.api.ApiApi;
import java.nio.file.Files;
import java.nio.file.Path;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.client.support.RestClientAdapter;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;

/** PROBE S7B (2026-12-10) - a LABELLED probe test, never the anchor's: the S7 probe's ProbeS7ClientTest + one route more (orderPage). Course 9's
 *  generated client (ApiApi) against a RUNNING TiffinBox (probe.url), with a bearer token read from a 600 file (probe.tokenfile - never printed)
 *  and without. Prints "S7BCLIENT ..." lines with status and entry COUNT only (never a body); asserts nothing. */
class ProbeS7BClientTest {
    private static ApiApi api(String url, String token) {
        RestClient.Builder b = RestClient.builder().baseUrl(url);
        if (token != null) b.defaultHeader("Authorization", "Bearer " + token);
        return HttpServiceProxyFactory.builderFor(RestClientAdapter.create(b.build())).build().createClient(ApiApi.class);
    }

    private interface Call { String run() throws Exception; }

    private static void call(String label, Call c) {
        try {
            System.out.println("S7BCLIENT " + label + " -> " + c.run());
        } catch (RestClientResponseException e) {
            System.out.println("S7BCLIENT " + label + " -> " + e.getStatusCode().value() + " (" + e.getClass().getSimpleName() + ")");
        } catch (Exception e) {
            System.out.println("S7BCLIENT " + label + " -> " + e.getClass().getSimpleName());
        }
    }

    @Test
    void generatedClientWithAndWithoutAToken() throws Exception {
        String url = System.getProperty("probe.url"); String tf = System.getProperty("probe.tokenfile");
        if (url == null || tf == null) { System.out.println("S7BCLIENT skipped (no probe.url / probe.tokenfile)"); return; }
        String token = Files.readString(Path.of(tf)).strip();
        ApiApi with = api(url, token), without = api(url, null);
        call("with-token customerFields(null)", () -> { var r = with.customerFields(null); return r.getStatusCode().value() + " · entries " + (r.getBody() == null ? "null" : r.getBody().size()); });
        call("with-token orderPage(newest)", () -> { var r = with.orderPage("newest", null, null, null); return r.getStatusCode().value() + " · items " + (r.getBody() == null ? "null" : r.getBody().getItems().size()); });
        call("no-token customerFields(null)", () -> { var r = without.customerFields(null); return r.getStatusCode().value() + ""; });
        call("no-token orderPage(newest)", () -> { var r = without.orderPage("newest", null, null, null); return r.getStatusCode().value() + ""; });
    }
}
