package com.tiffinbox.web;

import com.tiffinbox.CustomerRepository;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;
import org.mockito.Mockito;
import org.springframework.aop.support.AopUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.cache.CacheManager;
import org.springframework.cache.interceptor.SimpleKey;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.test.context.bean.override.mockito.MockitoSpyBean;

/**
 * HARNESS (Course 11 unit 04 evidence, LABELLED copy) - what each override puts where the @Cacheable repository was. One definition
 * for every row: clear the "customers" cache, call findAll() twice, then: proxy = AopUtils.isAopProxy(the injected bean); cache entry =
 * customers.get(SimpleKey.EMPTY) != null; invocations = Mockito's recorded findAll() calls on the bean (n/a when it is not a mock or spy).
 */
class ProbeU04OverridesTest {

	static void report(String label, CustomerRepository repo, CacheManager caches) throws Exception {
		caches.getCache("customers").clear();
		Object a = repo.findAll();
		Object b = repo.findAll();
		boolean cached = caches.getCache("customers").get(SimpleKey.EMPTY) != null;
		var md = Mockito.mockingDetails(repo);
		String inv = (md.isMock() || md.isSpy())
				? String.valueOf(md.getInvocations().stream().filter(i -> i.getMethod().getName().equals("findAll")).count()) : "n/a";
		System.out.println("U04 OVERRIDE " + label + " · proxy=" + AopUtils.isAopProxy(repo) + " · mock=" + md.isMock() + " · spy="
				+ md.isSpy() + " · cacheEntryAfterTwoCalls=" + cached + " · sameResultObject=" + (a == b) + " · findAll invocations recorded="
				+ inv + " · class=" + repo.getClass().getName().replaceAll("\\$\\$.*", "\\$\\$<generated>").replaceAll("\\$MockitoMock\\$.*", "\\$MockitoMock\\$<generated>"));
	}

	@TiffinBoxSpringTest
	@Nested
	class Real {
		@Autowired CustomerRepository repo;
		@Autowired CacheManager caches;
		@Test void real() throws Exception { report("real (no override)", repo, caches); }
	}

	@TiffinBoxSpringTest
	@Nested
	class Mock {
		@MockitoBean CustomerRepository repo;
		@Autowired CacheManager caches;
		@Test void mock() throws Exception { report("@MockitoBean", repo, caches); }
	}

	@TiffinBoxSpringTest
	@Nested
	class Spy {
		@MockitoSpyBean CustomerRepository repo;
		@Autowired CacheManager caches;
		@Test void spy() throws Exception { report("@MockitoSpyBean", repo, caches); }
	}

	@TiffinBoxSpringTest
	@Nested
	class Replaced {
		@TestBean CustomerRepository repo;
		@Autowired CacheManager caches;
		static CustomerRepository repo() { return Mockito.mock(CustomerRepository.class); }
		@Test void testBean() throws Exception { report("@TestBean (its factory returns a plain Mockito mock)", repo, caches); }
	}

	@TiffinBoxSpringTest
	@Nested
	class SpyFinal {
		@MockitoSpyBean TiffinBoxServer server;
		@Test void spyFinal() {
			System.out.println("U04 OVERRIDE @MockitoSpyBean on public final TiffinBoxServer (final: "
					+ java.lang.reflect.Modifier.isFinal(TiffinBoxServer.class.getModifiers()) + ") · spy=" + Mockito.mockingDetails(server).isSpy()
					+ " · class=" + server.getClass().getName().replaceAll("\\$MockitoMock\\$.*", "\\$MockitoMock\\$<generated>"));
		}
	}
}
