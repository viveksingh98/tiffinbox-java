package ev12x;

import static org.assertj.core.api.Assertions.assertThat;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.util.List;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;

/** Course 11 unit 12 exercise: "This test should fail if the cookie loses SameSite. It passes through MockMvc. Move it to the socket." */
@SpringBootTest(classes = TiffinBoxApp.class, webEnvironment = WebEnvironment.RANDOM_PORT, properties = "tiffinbox.shutdown-token=not-the-real-token")
class SessionCookieSameSiteTest {

    @LocalServerPort int port;

    @Test
    void theSessionCookieKeepsSameSite() throws Exception {
        HttpRequest request = HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + "/dashboard")).header("Accept", "text/html").build();
        List<String> setCookie;
        try (HttpClient http = HttpClient.newHttpClient()) {
            setCookie = http.send(request, HttpResponse.BodyHandlers.discarding()).headers().allValues("Set-Cookie");
        }
        System.out.println("EV12X " + getClass().getName() + " Set-Cookie " + setCookie.toString().replaceAll("JSESSIONID=[0-9A-F]{32}", "JSESSIONID=<masked>"));
        assertThat(setCookie).allSatisfy(cookie -> assertThat(cookie).contains("SameSite=Lax"));
    }
}
