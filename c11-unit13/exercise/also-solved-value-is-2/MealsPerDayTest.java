package ev13x;

import static org.mockito.BDDMockito.given;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.httpBasic;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;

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
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest(classes = TiffinBoxApp.class, properties = "tiffinbox.shutdown-token=not-the-real-token")
@AutoConfigureMockMvc
class MealsPerDayTest {
    @Autowired MockMvc mvc;
    @MockitoBean CustomerRepository repo;
    @Value("${tiffinbox.users.asha}") String ashaPassword;

    @Test
    void ravisMealsPerDayIsTwo() throws Exception {
        given(repo.findAll()).willReturn(List.of(new Customer("Ravi", 2, 120, "VEG")));
        mvc.perform(get("/customers").with(httpBasic("Asha", ashaPassword)))
                .andExpect(jsonPath("$[0].mealsPerDay").value(org.hamcrest.Matchers.is(2)));
    }
}
