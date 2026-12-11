package com.tiffinbox.web;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

/** HARNESS (Course 11 unit 04, LABELLED): enforceOverride = true on a type with no bean here (Leaderboard is @Profile("dev")) - the context must fail. */
@TiffinBoxSpringTest
class ProbeU04EnforceTest {
	@MockitoBean(enforceOverride = true) Leaderboard leaderboard;
	@Test void loads() { }
}
