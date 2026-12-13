package ev15x;

import com.tiffinbox.Customer;
import com.tiffinbox.CustomerEntity;
import com.tiffinbox.CustomerEntityRepository;
import com.tiffinbox.CustomerRepository;
import com.tiffinbox.MealType;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoMoreInteractions;

import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.context.ApplicationEventPublisher;

/** Course 11 unit 15's exercise: "The swap ships green. Make the mock test catch it." (see ../QUESTION.txt). */
class SwapTest {

    @Test
    void ashaIsStoredAsGiven() throws Exception {
        var customers = mock(CustomerEntityRepository.class);
        ApplicationEventPublisher events = e -> { };
        new CustomerRepository(customers, events).add(new Customer("Asha", 2, 120, "VEG"));
        var saved = ArgumentCaptor.forClass(CustomerEntity.class);
        verify(customers).save(saved.capture());
        assertThat(saved.getValue().getMealsPerDay()).as("mealsPerDay").isEqualTo(2);
        assertThat(saved.getValue().getPricePerMeal()).as("pricePerMeal").isEqualTo(120);
    }
}
