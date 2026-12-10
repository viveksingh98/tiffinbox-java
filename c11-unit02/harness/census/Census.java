package census;

import java.io.File;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.IdentityHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TreeMap;
import java.util.concurrent.atomic.AtomicInteger;

import org.springframework.boot.autoconfigure.condition.ConditionEvaluationReport;
import org.springframework.context.ApplicationContext;
import org.springframework.context.ApplicationEvent;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.context.Lifecycle;
import org.springframework.context.SmartLifecycle;
import org.springframework.context.event.ApplicationContextEvent;
import org.springframework.core.Ordered;
import org.springframework.test.context.TestContext;
import org.springframework.test.context.TestExecutionListener;
import org.springframework.test.context.cache.ContextCache;

/**
 * HARNESS (Course 11 S1 probe; Course 11 unit 02 evidence: + the fork's JVM arguments, raw listener ports for the match made
 * before masking) - never in the anchor. Prints, per test class, the context it ran in (masked by order of first
 * appearance), its beans, the cache's statistics, the key's ingredients, the DataSource URL, Lifecycle beans with isPauseable,
 * virtual threads (jcmd JSON dump of its own pid), the web server's bind (lsof), context events.
 */
public class Census implements TestExecutionListener, Ordered {

	private static final Map<ApplicationContext, Integer> IDS = new IdentityHashMap<>();
	private static final AtomicInteger NEXT = new AtomicInteger(1);
	private static final Map<Class<?>, Boolean> SEEN = new IdentityHashMap<>();
	private static final long PID = ProcessHandle.current().pid();
	private static volatile boolean hooked;

	@Override
	public int getOrder() {
		return Ordered.LOWEST_PRECEDENCE;
	}

	// A context closed by the JVM's shutdown hooks (the cache's contexts at the fork's end) prints nothing: that output races the fork's
	// exit and reached Maven's log in one receipt of five (EV02-FIN run a, row p8). Shutdown in progress = addShutdownHook throws.
	static boolean shuttingDown() {
		try {
			Thread probe = new Thread(() -> { });
			Runtime.getRuntime().addShutdownHook(probe);
			Runtime.getRuntime().removeShutdownHook(probe);
			return false;
		}
		catch (IllegalStateException ex) {
			return true;
		}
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
		if (c == null) {
			return "cache=?";
		}
		return "size=" + c.size() + " hits=" + c.getHitCount() + " misses=" + c.getMissCount() + " parents="
				+ c.getParentContextCount();
	}

	private static String key(TestContext tc) {
		try {
			Field f = tc.getClass().getDeclaredField("mergedConfig");
			f.setAccessible(true);
			Object mcc = f.get(tc);
			String s = String.valueOf(mcc);
			return s.replaceAll("@[0-9a-f]{4,}", "@<id>").replaceAll("testClass = [^,]+, ", "");
		}
		catch (Exception ex) {
			return "key=?";
		}
	}

	private static int failures(TestContext tc) {
		try {
			Field f = tc.getClass().getDeclaredField("mergedConfig");
			f.setAccessible(true);
			return cache().getFailureCount((org.springframework.test.context.MergedContextConfiguration) f.get(tc));
		}
		catch (Exception ex) {
			return -1;
		}
	}

	@Override
	public void beforeTestClass(TestContext tc) {
		if (!hooked) {
			hooked = true;
			System.out.println("CENSUS fork pid=<pid> locale=" + Locale.getDefault() + " pause="
					+ System.getProperty("spring.test.context.cache.pause", "<unset>") + " maxSize="
					+ System.getProperty("spring.test.context.cache.maxSize", "<unset>") + " threshold="
					+ System.getProperty("spring.test.context.failure.threshold", "<unset>") + " argLine="
					+ String.join(" ", java.lang.management.ManagementFactory.getRuntimeMXBean().getInputArguments()));
			try {
				Object sid = Class.forName("org.testcontainers.DockerClientFactory").getField("SESSION_ID").get(null);
				System.out.println("CENSUS tc-session-id " + sid);
			}
			catch (Throwable ex) {
				System.out.println("CENSUS tc-session-id none (" + ex.getClass().getSimpleName() + ")");
			}
			Runtime.getRuntime().addShutdownHook(new Thread(() -> System.out.println("CENSUS fork-end " + stats() + " listen-raw " + rawPorts())));
		}
		System.out.println("CENSUS before-class " + tc.getTestClass().getName() + " " + stats());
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
			System.out.println("CENSUS class=" + k.getName() + " context=FAILED " + stats() + " failuresForKey="
					+ failures(tc) + " cause=" + ex.getClass().getSimpleName());
			return;
		}
		boolean fresh = !IDS.containsKey(ctx);
		if (fresh) {
			IDS.put(ctx, NEXT.getAndIncrement());
			if (ctx instanceof ConfigurableApplicationContext cac) {
				int id = IDS.get(ctx);
				cac.addApplicationListener((ApplicationEvent e) -> {
					if (e instanceof ApplicationContextEvent && !(e instanceof org.springframework.context.event.ContextRefreshedEvent) && !shuttingDown()) {
						System.out.println("CENSUS event ctx#" + id + " " + e.getClass().getSimpleName());
					}
				});
			}
		}
		int id = IDS.get(ctx);
		String[] names = ctx.getBeanDefinitionNames();
		int tb = 0;
		for (String n : names) {
			try {
				Class<?> t = ctx.getType(n);
				if (t != null && t.getName().startsWith("com.tiffinbox")) {
					tb++;
				}
			}
			catch (Throwable ignored) {
			}
		}
		System.out.println("CENSUS class=" + k.getName() + " ctx#" + id + (fresh ? " NEW" : " reused") + " beans="
				+ names.length + " tiffinbox=" + tb + " " + stats() + " failuresForKey=" + failures(tc));
		if (!fresh) {
			return;
		}
		System.out.println("CENSUS key ctx#" + id + " " + key(tc));
		try {
			Object ds = ctx.getBean("dataSource");
			Method m = ds.getClass().getMethod("getJdbcUrl");
			System.out.println("CENSUS ds ctx#" + id + " " + m.invoke(ds));
		}
		catch (Throwable ex) {
			System.out.println("CENSUS ds ctx#" + id + " none (" + ex.getClass().getSimpleName() + ")");
		}
		try {
			Map<String, Lifecycle> lc = new TreeMap<>(ctx.getBeansOfType(Lifecycle.class, false, false));
			List<String> parts = new ArrayList<>();
			for (Map.Entry<String, Lifecycle> e : lc.entrySet()) {
				Lifecycle l = e.getValue();
				String p = (l instanceof SmartLifecycle s) ? String.valueOf(s.isPauseable()) : "n/a(Lifecycle)";
				parts.add(e.getKey() + "[" + l.getClass().getSimpleName().replaceAll("\\$\\$.*", "") + " running="
						+ l.isRunning() + " pauseable=" + p + "]");
			}
			System.out.println("CENSUS lifecycle ctx#" + id + " " + parts.size() + " " + parts);
		}
		catch (Throwable ex) {
			System.out.println("CENSUS lifecycle ctx#" + id + " ? " + ex);
		}
		try {
			if (ctx instanceof ConfigurableApplicationContext cac) {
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
				System.out.println("CENSUS conditions ctx#" + id + " positive=" + pos + " negative=" + neg
						+ " unconditional=" + r.getUnconditionalClasses().size() + " exclusions=" + r.getExclusions().size());
			}
		}
		catch (Throwable ex) {
			System.out.println("CENSUS conditions ctx#" + id + " ? " + ex.getClass().getSimpleName());
		}
		try {
			int filters = ctx.getBeanNamesForType(jakarta.servlet.Filter.class, true, false).length;
			int regs = ctx.getBeanNamesForType(org.springframework.boot.web.servlet.FilterRegistrationBean.class, true, false).length;
			int chains = 0;
			try {
				chains = ctx.getBeanNamesForType(Class.forName("org.springframework.security.web.SecurityFilterChain"), true, false).length;
			}
			catch (Throwable ignored) {
			}
			System.out.println("CENSUS web ctx#" + id + " filterBeans=" + filters + " filterRegistrations=" + regs
					+ " securityFilterChains=" + chains + " contextClass=" + ctx.getClass().getSimpleName());
		}
		catch (Throwable ex) {
			System.out.println("CENSUS web ctx#" + id + " ? " + ex.getClass().getSimpleName());
		}
		try {
			Method gws = ctx.getClass().getMethod("getWebServer");
			Object ws = gws.invoke(ctx);
			System.out.println("CENSUS webserver ctx#" + id + " " + (ws == null ? "none" : ws.getClass().getSimpleName()));
		}
		catch (NoSuchMethodException ex) {
			System.out.println("CENSUS webserver ctx#" + id + " none (not a web-server context)");
		}
		catch (Throwable ex) {
			System.out.println("CENSUS webserver ctx#" + id + " ? " + ex.getClass().getSimpleName());
		}
		System.out.println("CENSUS listen ctx#" + id + " " + run("lsof", "-nP", "-a", "-p", String.valueOf(PID), "-iTCP", "-sTCP:LISTEN")
				.lines().skip(1).map(l -> l.replaceAll(".* (\\S+) \\(LISTEN\\)", "$1").replaceAll(":\\d+$", ":<port>"))
				.toList());
		System.out.println("CENSUS listen-raw ctx#" + id + " " + rawPorts());
		if (Boolean.getBoolean("census.threads")) {
			threads(id);
		}
	}

	private static void threads(int id) {
		try {
			File f = File.createTempFile("census-td-", ".json");
			f.delete();
			run("jcmd", String.valueOf(PID), "Thread.dump_to_file", "-format=json", f.getAbsolutePath());
			String j = Files.readString(f.toPath());
			int virt = count(j, "\"virtual\": true");
			int all = count(j, "\"tid\":");
			// thread containers' names
			List<String> containers = new ArrayList<>();
			var m = java.util.regex.Pattern.compile("\"container\": \"([^\"]+)\"").matcher(j);
			Map<String, Integer> byC = new TreeMap<>();
			while (m.find()) {
				String c = m.group(1).replaceAll("@[0-9a-f]+", "@<id>");
				byC.merge(c, 1, Integer::sum);
			}
			System.out.println("CENSUS threads ctx#" + id + " total=" + all + " virtual=" + virt + " containers=" + byC);
			f.delete();
		}
		catch (Throwable ex) {
			System.out.println("CENSUS threads ctx#" + id + " ? " + ex);
		}
	}

	private static List<String> rawPorts() {
		return run("lsof", "-nP", "-a", "-p", String.valueOf(PID), "-iTCP", "-sTCP:LISTEN").lines().skip(1)
				.map(l -> l.replaceAll(".* (\\S+) \\(LISTEN\\)", "$1")).sorted().toList();
	}

	private static int count(String s, String sub) {
		int n = 0, i = 0;
		while ((i = s.indexOf(sub, i)) >= 0) {
			n++;
			i += sub.length();
		}
		return n;
	}

	static String run(String... cmd) {
		try {
			Process p = new ProcessBuilder(cmd).redirectErrorStream(true).start();
			String out = new String(p.getInputStream().readAllBytes());
			p.waitFor();
			return out;
		}
		catch (Exception ex) {
			return "ERR " + ex;
		}
	}

	@Override
	public void afterTestClass(TestContext tc) {
		System.out.println("CENSUS after-class " + tc.getTestClass().getName() + " " + stats());
	}

}
