package ev12x;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import java.util.List;

import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.web.servlet.MockMvc;

/** Course 11 unit 12 exercise: "This test should fail if the cookie loses SameSite. It passes through MockMvc. Move it to the socket." */
@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
@AutoConfigureMockMvc
class SessionCookieSameSiteTest {

    @Autowired MockMvc mvc;

    @Test
    void theSessionCookieKeepsSameSite() throws Exception {
        List<String> setCookie = mvc.perform(get("/dashboard").accept("text/html")).andReturn().getResponse().getHeaders("Set-Cookie");
        System.out.println("EV12X " + getClass().getName() + " Set-Cookie " + setCookie.toString().replaceAll("JSESSIONID=[0-9A-F]{32}", "JSESSIONID=<masked>"));
        assertThat(setCookie).allSatisfy(cookie -> assertThat(cookie).contains("SameSite=Lax"));
    }
}
