package probe03;

import com.tiffinbox.Customer;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.json.JsonTest;
import org.springframework.boot.test.json.JacksonTester;
import org.springframework.test.context.ContextConfiguration;
import slice.WebSlice;

/** HARNESS (Course 11 unit 03): @JsonTest from WebSlice on the Customer record - the round trip both ways, printed. */
@JsonTest(properties = "tiffinbox.shutdown-token=not-the-real-token")
@ContextConfiguration(classes = WebSlice.class)
class ProbeJsonTest {
    static final String RAVI = "{\"name\":\"Ravi\",\"mealsPerDay\":2,\"pricePerMeal\":120,\"mealType\":\"VEG\"}";
    @Autowired JacksonTester<Customer> json;

    @Test
    void roundTrip() throws Exception {
        Customer read = json.parseObject(RAVI);
        String written = json.write(read).getJson();
        System.out.println("U03 JSON read " + RAVI + " -> " + read);
        System.out.println("U03 JSON wrote " + read + " -> " + written);
        System.out.println("U03 JSON round trip: written equals read text " + (written.equals(RAVI) ? "yes" : "NO")
                + " · read equals new Customer(Ravi, 2, 120, VEG) " + (read.equals(new Customer("Ravi", 2, 120, "VEG")) ? "yes" : "NO"));
    }
}
