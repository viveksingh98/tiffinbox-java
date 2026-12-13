package ev13x;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.BDDMockito.given;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.httpBasic;

import java.util.List;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerRepository;
import com.tiffinbox.web.TiffinBoxApp;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.web.servlet.assertj.MockMvcTester;

@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
@AutoConfigureMockMvc
class MealsPerDayTest {
    @Autowired MockMvcTester tester;
    @MockitoBean CustomerRepository repo;
    @Value("${tiffinbox.users.asha}") String ashaPassword;

    @Test
    void ravisMealsPerDayIsTwo() throws Exception {
        given(repo.findAll()).willReturn(List.of(new Customer("Ravi", 2, 120, "VEG")));
        assertThat(tester.get().uri("/customers").with(httpBasic("Asha", ashaPassword)))
                .bodyJson().extractingPath("$[0].mealsPerDay").isEqualTo("2");
    }
}
