package com.tiffinbox.web;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;

/** BLUE C10-S2 candidate (U13): the registration options a signed-in Asha receives name the relying party `localhost` - a name, not an
 * address; anonymous gets no options. (The browser's own refusal of an IP relying party is the receipt's, in sealed Chrome.) */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
class PasskeyOptionsTest {

    @LocalServerPort int port;

    @Test
    void ashasRegistrationOptionsNameTheRelyingPartyLocalhost() throws Exception {
        SignedIn asha = new SignedIn(port);
        HttpResponse<String> r = asha.send(HttpRequest.newBuilder(asha.uri("/webauthn/register/options")).POST(HttpRequest.BodyPublishers.noBody()), "POST");
        assertThat(r.statusCode()).isEqualTo(200);
        assertThat(r.body()).contains("\"rp\":{\"id\":\"localhost\",\"name\":\"TiffinBox\"}").contains("\"challenge\":");
    }

    @Test
    void anonymousGetsNoOptions() throws Exception {
        var http = java.net.http.HttpClient.newHttpClient();
        HttpResponse<String> r = http.send(HttpRequest.newBuilder(java.net.URI.create("http://127.0.0.1:" + port + "/webauthn/register/options")).POST(HttpRequest.BodyPublishers.noBody()).build(), HttpResponse.BodyHandlers.ofString());
        assertThat(r.statusCode()).isIn(401, 403);
    }
}
