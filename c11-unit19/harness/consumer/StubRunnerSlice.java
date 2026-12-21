package slice;

import org.springframework.context.annotation.Configuration;

/**
 * Course 11, unit 19 (harness only): the consumer test's empty configuration - in package slice, outside com.tiffinbox, so no
 * TiffinBoxApp-style scan of com.tiffinbox could pick it up (S11.39). Stub Runner's own configuration comes from @AutoConfigureStubRunner.
 */
@Configuration(proxyBeanMethods = false)
public class StubRunnerSlice {
}
