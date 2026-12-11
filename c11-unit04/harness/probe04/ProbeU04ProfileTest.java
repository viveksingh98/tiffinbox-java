package com.tiffinbox.web;

import com.tiffinbox.TiffinBoxProperties;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.env.Environment;
import org.springframework.test.context.ActiveProfiles;

/** HARNESS (Course 11 unit 04, LABELLED): @ActiveProfiles("test") + application-test.yaml against the annotation's properties=. */
@TiffinBoxSpringTest
@ActiveProfiles("test")
class ProbeU04ProfileTest {
	@Autowired TiffinBoxProperties settings;
	@Autowired Environment env;
	@Test void reads() { System.out.println("U04 PROFILE " + ProbeU04EnvTest.line(settings, env)); }
}
