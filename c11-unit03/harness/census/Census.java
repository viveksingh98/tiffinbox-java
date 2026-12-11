package census;

import java.lang.annotation.Annotation;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.net.URL;
import java.util.ArrayList;
import java.util.Collections;
import java.util.IdentityHashMap;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import org.springframework.boot.autoconfigure.condition.ConditionEvaluationReport;
import org.springframework.context.ApplicationContext;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.core.Ordered;
import org.springframework.test.context.TestContext;
import org.springframework.test.context.TestExecutionListener;
import org.springframework.test.context.cache.ContextCache;

/**
 * HARNESS (Course 11 unit 03 evidence; unit 01's census cut to what a slice table needs, and made to compile in tiffinbox-client's test
 * class path too: no servlet, JPA, Redis, Mongo or Elasticsearch type is named in code - each is looked up by its class name, and a class
 * not on the path prints "n/a"). Never in the anchor. ONE census definition for every row it prints:
 *   beans      = ctx.getBeanDefinitionNames().length;
 *   tiffinbox  = bean definitions whose type (ctx.getType) is in a com.tiffinbox package (a JDK proxy's type is not: such a bean whose
 *                interface is a com.tiffinbox one is printed apart, "tiffinbox-proxies", and is NOT in the count);
 *   imports    = the classes in the ImportsContextCustomizer's key of the context's MergedContextConfiguration (what the key lists);
 *   conditions = ConditionEvaluationReport: sources fully matched / not / unconditional classes / exclusions;
 *   cells      = getBeanNamesForType(T, true, false).length for each named type T, plus the context's web server (getWebServer()).
 */
public class Census implements TestExecutionListener, Ordered {

	private static final Map<ApplicationContext, Integer> IDS = new IdentityHashMap<>();
	private static final AtomicInteger NEXT = new AtomicInteger(1);
	private static final Map<Class<?>, Boolean> SEEN = new IdentityHashMap<>();
	private static volatile boolean hooked;

	static final String[][] CELLS = {
			{ "DataSource", "javax.sql.DataSource" },
			{ "CacheManager", "org.springframework.cache.CacheManager" },
			{ "MockMvc", "org.springframework.test.web.servlet.MockMvc" },
			{ "SecurityFilterChain", "org.springframework.security.web.SecurityFilterChain" },
			{ "EntityManagerFactory", "jakarta.persistence.EntityManagerFactory" },
			{ "JdbcClient", "org.springframework.jdbc.core.simple.JdbcClient" },
			{ "JsonMapper", "tools.jackson.databind.json.JsonMapper" },
			{ "MockRestServiceServer", "org.springframework.test.web.client.MockRestServiceServer" },
			{ "RedisConnectionFactory", "org.springframework.data.redis.connection.RedisConnectionFactory" },
			{ "StringRedisTemplate", "org.springframework.data.redis.core.StringRedisTemplate" },
			{ "MongoTemplate", "org.springframework.data.mongodb.core.MongoTemplate" },
			{ "ElasticsearchOperations", "org.springframework.data.elasticsearch.core.ElasticsearchOperations" } };

	@Override
	public int getOrder() {
		return Ordered.LOWEST_PRECEDENCE;
	}

	private static ContextCache cache() {
		try {
			Class<?> c = Class.forName("org.springframework.test.context.cache.DefaultCacheAwareContextLoaderDelegate");
			Field f = c.getDeclaredField("defaultContextCache");
			f.setAccessible(true);
			return (ContextCache) f.get(null);
		}
		catch (Exception ex) {
			return null;
		}
	}

	private static String stats() {
		ContextCache c = cache();
		return c == null ? "cache=?" : "size=" + c.size() + " misses=" + c.getMissCount();
	}

	private static String key(TestContext tc) {
		try {
			Field f = tc.getClass().getDeclaredField("mergedConfig");
			f.setAccessible(true);
			return String.valueOf(f.get(tc));
		}
		catch (Exception ex) {
			return "key=?";
		}
	}

	/** Every annotation on the test class, followed through meta-annotations, that itself carries @ImportAutoConfiguration. */
	private static Set<String> autoConfigureAnnotations(Class<?> k) {
		Set<String> out = new TreeSet<>();
		walk(k.getAnnotations(), out, Collections.newSetFromMap(new IdentityHashMap<>()));
		return out;
	}

	private static void walk(Annotation[] as, Set<String> out, Set<Class<?>> seen) {
		for (Annotation a : as) {
			Class<?> t = a.annotationType();
			if (t.getName().startsWith("java.lang.annotation") || !seen.add(t)) {
				continue;
			}
			for (Annotation m : t.getAnnotations()) {
				if (m.annotationType().getName().equals("org.springframework.boot.autoconfigure.ImportAutoConfiguration")) {
					out.add(t.getName());
				}
			}
			walk(t.getAnnotations(), out, seen);
		}
	}

	@Override
	public void beforeTestClass(TestContext tc) {
		if (!hooked) {
			hooked = true;
			System.out.println("CENSUS fork locale=" + Locale.getDefault() + " argLine="
					+ String.join(" ", java.lang.management.ManagementFactory.getRuntimeMXBean().getInputArguments()));
		}
		System.out.println("CENSUS before-class " + tc.getTestClass().getName());
	}

	@Override
	public void prepareTestInstance(TestContext tc) {
		Class<?> k = tc.getTestClass();
		if (SEEN.containsKey(k)) {
			return;
		}
		SEEN.put(k, true);
		ApplicationContext ctx;
		try {
			ctx = tc.getApplicationContext();
		}
		catch (Throwable ex) {
			System.out.println("CENSUS class=" + k.getName() + " context=FAILED " + stats() + " cause=" + ex.getClass().getSimpleName());
			return;
		}
		boolean fresh = !IDS.containsKey(ctx);
		if (fresh) {
			IDS.put(ctx, NEXT.getAndIncrement());
		}
		int id = IDS.get(ctx);
		String[] names = ctx.getBeanDefinitionNames();
		int tb = 0;
		List<String> tbNames = new ArrayList<>();
		List<String> proxies = new ArrayList<>();
		for (String n : names) {
			try {
				Class<?> t = ctx.getType(n);
				if (t != null && t.getName().startsWith("com.tiffinbox")) {
					tb++;
					tbNames.add(t.getName().replaceAll("\\$\\$.*", "").replaceAll("\\$MockitoMock\\$.*", "\\$MockitoMock\\$<generated>"));   // Mockito's class suffix varies run to run
				}
				else if (t != null && java.lang.reflect.Proxy.isProxyClass(t)) {
					for (Class<?> i : t.getInterfaces()) {
						if (i.getName().startsWith("com.tiffinbox")) {
							proxies.add(n + ":" + i.getName());
						}
					}
				}
			}
			catch (Throwable ignored) {
			}
		}
		System.out.println("CENSUS class=" + k.getName() + " ctx#" + id + (fresh ? " NEW" : " reused") + " beans=" + names.length
				+ " tiffinbox=" + tb + " " + stats());
		if (!fresh) {
			return;
		}
		Collections.sort(tbNames);
		System.out.println("CENSUS tiffinbox-types ctx#" + id + " " + tbNames);
		System.out.println("CENSUS tiffinbox-proxies ctx#" + id + " " + proxies.size() + " " + proxies);
		String key = key(tc);
		Matcher m = Pattern.compile("ImportsContextCustomizer@[0-9a-f]+ key = \\[([^\\]]*)\\]").matcher(key);
		if (m.find()) {
			Set<String> imp = new TreeSet<>();
			for (String s : m.group(1).split(",")) {
				if (!s.isBlank()) {
					imp.add(s.trim());
				}
			}
			System.out.println("CENSUS imports ctx#" + id + " count=" + imp.size() + " " + imp);
		}
		else {
			System.out.println("CENSUS imports ctx#" + id + " count=0 (no ImportsContextCustomizer in the key)");
		}
		Set<String> acs = autoConfigureAnnotations(k);
		System.out.println("CENSUS ac-annotations ctx#" + id + " " + acs.size() + " " + acs);
		for (String a : acs) {
			List<String> jars = new ArrayList<>();
			try {
				var urls = Thread.currentThread().getContextClassLoader().getResources("META-INF/spring/" + a + ".imports");
				while (urls.hasMoreElements()) {
					URL u = urls.nextElement();
					String s = u.toString();
					Matcher j = Pattern.compile("([^/!]+\\.jar)!").matcher(s);
					jars.add(j.find() ? j.group(1) : s.replaceAll(".*/target/", "target/"));
				}
			}
			catch (Exception ex) {
				jars.add("? " + ex.getClass().getSimpleName());
			}
			Collections.sort(jars);
			System.out.println("CENSUS ac-file ctx#" + id + " " + a + " " + jars);
		}
		if (ctx instanceof ConfigurableApplicationContext cac) {
			try {
				ConditionEvaluationReport r = ConditionEvaluationReport.get(cac.getBeanFactory());
				int pos = 0, neg = 0;
				for (var e : r.getConditionAndOutcomesBySource().values()) {
					if (e.isFullMatch()) {
						pos++;
					}
					else {
						neg++;
					}
				}
				System.out.println("CENSUS conditions ctx#" + id + " positive=" + pos + " negative=" + neg + " unconditional="
						+ r.getUnconditionalClasses().size() + " exclusions=" + r.getExclusions().size());
			}
			catch (Throwable ex) {
				System.out.println("CENSUS conditions ctx#" + id + " ? " + ex.getClass().getSimpleName());
			}
			List<String> mocks = new ArrayList<>();
			for (String n : names) {
				Object b = cac.getBeanFactory().containsSingleton(n) ? cac.getBeanFactory().getSingleton(n) : null;
				try {
					if (b != null && org.mockito.Mockito.mockingDetails(b).isMock()) {
						mocks.add(n);
					}
				}
				catch (Throwable ignored) {
				}
			}
			System.out.println("CENSUS mocks ctx#" + id + " " + mocks.size() + " " + mocks);
		}
		List<String> cells = new ArrayList<>();
		for (String[] c : CELLS) {
			try {
				Class<?> t = Class.forName(c[1], false, Thread.currentThread().getContextClassLoader());
				cells.add(c[0] + "=" + ctx.getBeanNamesForType(t, true, false).length);
			}
			catch (Throwable ex) {
				cells.add(c[0] + "=n/a(class not on the path)");
			}
		}
		String ws;
		try {
			Method gws = ctx.getClass().getMethod("getWebServer");
			Object w = gws.invoke(ctx);
			ws = w == null ? "none" : w.getClass().getSimpleName();
		}
		catch (NoSuchMethodException ex) {
			ws = "none (not a web-server context)";
		}
		catch (Throwable ex) {
			ws = "? " + ex.getClass().getSimpleName();
		}
		System.out.println("CENSUS cells ctx#" + id + " " + String.join(" ", cells) + " webServer=" + ws + " contextClass="
				+ ctx.getClass().getSimpleName());
		try {
			Object ds = ctx.getBean(javax.sql.DataSource.class);
			String url;
			try (java.sql.Connection c = ((javax.sql.DataSource) ds).getConnection()) {
				url = c.getMetaData().getURL();
			}
			System.out.println("CENSUS ds ctx#" + id + " " + ds.getClass().getSimpleName() + " " + url.replaceAll("jdbc:h2:mem:[^;]*", "jdbc:h2:mem:<name>"));
		}
		catch (Throwable ex) {
			System.out.println("CENSUS ds ctx#" + id + " none (" + ex.getClass().getSimpleName() + ")");
		}
	}

}
