package com.tiffinbox.web;

import com.tiffinbox.TiffinBoxProperties;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.core.env.Environment;

/**
 * HARNESS (Course 11 unit 04, LABELLED): what the environment hands a test. The shutdown token is NEVER printed unless it is the
 * committed test literal: any other value prints as its shape (length, character classes) and the word <masked>.
 */
@TiffinBoxSpringTest
class ProbeU04EnvTest {
	@Autowired TiffinBoxProperties settings;
	@Autowired Environment env;

	static String line(TiffinBoxProperties s, Environment env) {
		String t = env.getProperty("tiffinbox.shutdown-token");
		String tok = t == null ? "null" : "not-the-real-token".equals(t) ? "not-the-real-token (the annotation's properties= literal)"
				: "<masked> (shape: " + t.length() + " chars, " + (t.matches("[a-z-]+") ? "[a-z-]+" : "other") + ")";
		return "cooks=" + s.cooks() + " · token=" + tok + " · probe.local=" + env.getProperty("probe.local") + " · probe.testyaml="
				+ env.getProperty("probe.testyaml") + " · activeProfiles=" + String.join(",", env.getActiveProfiles());
	}

	@Test void reads() { System.out.println("U04 ENV " + line(settings, env)); }
}
