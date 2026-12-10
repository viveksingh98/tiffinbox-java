package harness02;

import java.util.concurrent.atomic.AtomicInteger;
import org.springframework.context.SmartLifecycle;

/** HARNESS (Course 11 unit 02): a pauseable SmartLifecycle bean printing its own start / stop / pause calls across context switches. */
@org.springframework.context.annotation.Configuration(proxyBeanMethods = false)
public class PauseProbe {
    static final AtomicInteger STARTS = new AtomicInteger(), STOPS = new AtomicInteger(), PAUSES = new AtomicInteger();

    @org.springframework.context.annotation.Bean
    SmartLifecycle pauseProbeLifecycle() {
        return new SmartLifecycle() {
            volatile boolean running;
            @Override public void start() { running = true; System.out.println("PAUSEPROBE start #" + STARTS.incrementAndGet()); }
            @Override public void stop() { running = false; System.out.println("PAUSEPROBE stop #" + STOPS.incrementAndGet()); }
            @Override public void pause(Runnable callback) { System.out.println("PAUSEPROBE pause #" + PAUSES.incrementAndGet()); SmartLifecycle.super.pause(callback); }
            @Override public boolean isRunning() { return running; }
        };
    }
}
