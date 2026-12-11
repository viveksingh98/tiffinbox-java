package com.tiffinbox.web;

import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;

/** HARNESS (Course 11 unit 04, LABELLED, INSIDE com.tiffinbox ON PURPOSE): a TOP-LEVEL @TestConfiguration that no test imports. */
@TestConfiguration(proxyBeanMethods = false)
class ProbeTopTC {
	@Bean String probeTopBean() { return "top"; }
}
