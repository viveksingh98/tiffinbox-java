package com.tiffinbox.web;

import jakarta.servlet.Filter;
import java.util.Arrays;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.config.ConfigurableListableBeanFactory;
import org.springframework.context.ConfigurableApplicationContext;

/** HARNESS (Course 11 unit 04, LABELLED): the Filter beans of this MOCK context, by unit 01's named method and by the factory's full type match. */
@TiffinBoxSpringTest
class ProbeU04FilterCountTest {
	@Autowired ConfigurableApplicationContext ctx;
	@Test void count() {
		String[] a = ctx.getBeanNamesForType(Filter.class, true, false);
		ConfigurableListableBeanFactory f = ctx.getBeanFactory();
		String[] b = f.getBeanNamesForType(Filter.class, true, true);
		Arrays.sort(a); Arrays.sort(b);
		System.out.println("U04 FILTERS getBeanNamesForType(Filter, true, false) = " + a.length + " " + Arrays.toString(a));
		System.out.println("U04 FILTERS getBeanNamesForType(Filter, true, true)  = " + b.length + " " + Arrays.toString(b));
	}
}
