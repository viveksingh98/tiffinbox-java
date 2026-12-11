package com.tiffinbox.web;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ApplicationContext;
import org.springframework.test.context.bean.override.mockito.MockitoBean;

/** HARNESS (Course 11 unit 04, LABELLED): the same override WITHOUT enforceOverride - the default creates the bean. */
@TiffinBoxSpringTest
class ProbeU04DefaultTest {
	@MockitoBean Leaderboard leaderboard;
	@Autowired ApplicationContext ctx;
	@Test void loads() { System.out.println("U04 NOBEAN default (enforceOverride=false): context loaded · Leaderboard beans=" + ctx.getBeanNamesForType(Leaderboard.class).length + " · a mock=" + org.mockito.Mockito.mockingDetails(leaderboard).isMock()); }
}
