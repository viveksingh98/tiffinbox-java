package com.tiffinbox.web;

import org.junit.jupiter.api.Test;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;

/** HARNESS (Course 11 unit 04, LABELLED, INSIDE com.tiffinbox ON PURPOSE): a NESTED static @TestConfiguration; CtxProbe prints which contexts carry it. */
@TiffinBoxSpringTest
class ProbeU04ConfigTest {
	@TestConfiguration(proxyBeanMethods = false)
	static class Nested {
		@Bean String probeNestedBean() { return "nested"; }
	}
	@Test void which() { }
}
