package probe01;

import java.util.concurrent.locks.LockSupport;
import org.junit.jupiter.api.Test;
import org.springframework.context.annotation.Configuration;
import org.springframework.test.context.junit.jupiter.SpringJUnitConfig;

/** PLANT (Course 11 unit 01): ONE virtual thread left parked after the class, so the at-rest dump must count it (virtual=1, not 0). */
@SpringJUnitConfig(PlantVirtualTest.Empty.class)
class PlantVirtualTest {
    @Configuration static class Empty { }
    @Test void leavesOneVirtualThreadParked() {
        Thread.ofVirtual().name("plant-cook").start(LockSupport::park);
    }
}
