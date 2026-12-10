package harness02;
/** HARNESS (Course 11 unit 02): an initializer that does nothing - its presence alone is a key ingredient. */
public class ProbeInitializer implements org.springframework.context.ApplicationContextInitializer<org.springframework.context.ConfigurableApplicationContext> {
    @Override public void initialize(org.springframework.context.ConfigurableApplicationContext c) { }
}
