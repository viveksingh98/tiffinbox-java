package probe03;

import com.tiffinbox.Customer;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.json.JsonTest;
import org.springframework.boot.test.json.JacksonTester;
import org.springframework.test.context.ContextConfiguration;
import slice.WebSlice;

/** Course 11 unit 03 - THE EXERCISE: make this @JsonTest load. A NEAR MISS: it loads, but the round trip is gone - the check reads the round-trip lines, never the exit alone. */
@JsonTest(properties = "tiffinbox.shutdown-token=not-the-real-token")
@ContextConfiguration(classes = WebSlice.class)
class CustomerJsonTest {
    static final String RAVI = "{\"name\":\"Ravi\",\"mealsPerDay\":2,\"pricePerMeal\":120,\"mealType\":\"VEG\"}";
    @Autowired JacksonTester<Customer> json;

    @Test
    void loads() { }
}
