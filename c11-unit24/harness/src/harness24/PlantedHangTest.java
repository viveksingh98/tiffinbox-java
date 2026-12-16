package harness24;

import java.util.concurrent.CountDownLatch;
import org.junit.jupiter.api.Test;

/**
 * PLANTED (Course 11 S5 probe, 2026-12-15) - scratch copy only, never shipped. A hang by construction: the test waits on a latch that
 * nothing ever opens, so it never returns on its own, in any run, on any machine. No Spring, no thread of its own. Run only by -Dtest.
 */
class PlantedHangTest {

    @Test
    void waitsForALatchNobodyOpens() throws InterruptedException {
        new CountDownLatch(1).await();
    }
}
