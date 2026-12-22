package harness20;

import static org.assertj.core.api.Assertions.assertThat;

import au.com.dius.pact.provider.junit5.HttpTestTarget;
import au.com.dius.pact.provider.junit5.PactVerificationContext;
import au.com.dius.pact.provider.junitsupport.IgnoreNoPactsToVerify;
import au.com.dius.pact.provider.junitsupport.Provider;
import au.com.dius.pact.provider.junitsupport.State;
import au.com.dius.pact.provider.junitsupport.loader.PactFolder;
import au.com.dius.pact.provider.spring.spring7.PactVerificationSpring7Provider;
import com.tiffinbox.web.TiffinBoxApp;
import org.apache.hc.core5.http.HttpRequest;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.TestTemplate;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.http.HttpHeaders;
import org.springframework.jdbc.core.simple.JdbcClient;

/**
 * Course 11, unit 20: the API replays the client's pact file against the whole application on a real Tomcat, through TiffinBox's own
 * security chain. The replayed request is signed in as Ravi over HTTP Basic - the customer the path names.
 */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT,
        properties = "tiffinbox.shutdown-token=not-the-real-token")
@Provider("tiffinbox")
@PactFolder("pacts")
@IgnoreNoPactsToVerify
class CustomerPactVerificationTest {

    @LocalServerPort int port;
    @Autowired JdbcClient jdbc;
    @Value("${tiffinbox.users.ravi}") String ravisPassword;

    @BeforeEach
    void aimAtTheRunningApplication(PactVerificationContext pact) {
        if (pact != null) pact.setTarget(new HttpTestTarget("127.0.0.1", port));
    }

    @TestTemplate
    @ExtendWith(PactVerificationSpring7Provider.class)
    void replays(PactVerificationContext pact, HttpRequest request) {
        if (pact == null) return;
        request.setHeader(HttpHeaders.AUTHORIZATION, "Basic " + HttpHeaders.encodeBasicAuth("Ravi", ravisPassword, null));
        pact.verifyInteraction();
    }

    /** The state the client named. The seed (V2) already holds Ravi, so this checks him and adds nothing. */
    @State("Ravi exists")
    void raviExists() {
        assertThat(jdbc.sql("SELECT COUNT(*) FROM customer WHERE name = 'Ravi'").query(Integer.class).single()).isEqualTo(1);
    }
}
