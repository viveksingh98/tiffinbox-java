package harness02;
/** HARNESS (Course 11 unit 02): an extra configuration class with one bean - OUTSIDE com.tiffinbox, so TiffinBoxApp's scan never finds it (S11.21). */
@org.springframework.context.annotation.Configuration(proxyBeanMethods = false)
public class ProbeExtra {
    @org.springframework.context.annotation.Bean String probeExtraBean() { return "probe"; }
}
