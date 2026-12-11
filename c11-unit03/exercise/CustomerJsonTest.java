package probe03;

import com.tiffinbox.Customer;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.json.JsonTest;
import org.springframework.boot.test.json.JacksonTester;
import org.springframework.test.context.ContextConfiguration;
import slice.WebSlice;

/** Course 11 unit 03 - THE EXERCISE: make this @JsonTest load. As shipped it is BROKEN: WebSlice enables TiffinBoxProperties, a validated settings record, and nothing here gives its shutdownToken a value. */
@JsonTest
@ContextConfiguration(classes = WebSlice.class)
class CustomerJsonTest {
    static final String RAVI = "{\"name\":\"Ravi\",\"mealsPerDay\":2,\"pricePerMeal\":120,\"mealType\":\"VEG\"}";
    @Autowired JacksonTester<Customer> json;

    @Test
    void roundTrip() throws Exception {
        Customer read = json.parseObject(RAVI);
        String written = json.write(read).getJson();
        System.out.println("U03 EXERCISE read " + RAVI + " -> " + read);
        System.out.println("U03 EXERCISE wrote " + read + " -> " + written);
    }
}
