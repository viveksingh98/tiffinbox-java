package com.tiffinbox.web;

import com.tiffinbox.TiffinBoxProperties;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.core.env.Environment;
import org.springframework.test.context.ActiveProfiles;

/** HARNESS (Course 11 unit 04, LABELLED) - the mask's plant: the "test" profile and NO properties= literal, so application-test.yaml's token wins and must print as <masked>. */
@SpringBootTest(classes = TiffinBoxApp.class)
@ActiveProfiles("test")
class ProbeU04MaskTest {
	@Autowired TiffinBoxProperties settings;
	@Autowired Environment env;
	@Test void reads() { System.out.println("U04 MASKPLANT " + ProbeU04EnvTest.line(settings, env)); }
}
