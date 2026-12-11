package com.tiffinbox.web;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

/** HARNESS (Course 11 unit 04, LABELLED): an override by type where the context holds several beans of it (jakarta.servlet.Filter). */
@TiffinBoxSpringTest
class ProbeU04TwoBeansTest {
	@MockitoBean jakarta.servlet.Filter filter;
	@Test void loads() { }
}
