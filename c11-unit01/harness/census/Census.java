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
 * before masking; Course 11 unit 01 evidence: + the filter-bean count by ONE named method (and the eager one beside it), the web
 * server's own port matched to the fork's listeners BEFORE masking, a virtual-thread count at rest after each class, and an outbound
 * sampler at fixed points - before and after every test method and at each class's end - deduplicated per pid) - never in the anchor. Prints, per test class, the context it ran in (masked by order of first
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
			if (Boolean.getBoolean("census.outbound")) {
				List<String> l = new ArrayList<>(), o = new ArrayList<>();
				for (String h : new String[] { "127.0.0.1", "[::127.0.0.1]", "[::ffff:127.0.0.1]", "[::1]", "localhost", "192.0.2.1", "[2001:db8::1]", "10.0.0.127" }) {
					(loopback(h) ? l : o).add(h);
				}
				System.out.println("CENSUS outbound-classifier loopback " + l + " outbound " + o);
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
		if (ctx instanceof ConfigurableApplicationContext cac) {
			List<String> mocks = new ArrayList<>();
			for (String n : names) {
				Object b = cac.getBeanFactory().containsSingleton(n) ? cac.getBeanFactory().getSingleton(n) : null;
				if (b != null && org.mockito.Mockito.mockingDetails(b).isMock()) {
					mocks.add(n);
				}
			}
			System.out.println("CENSUS mocks ctx#" + id + " " + mocks.size() + " " + mocks);
		}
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
			int filtersEager = ctx.getBeanNamesForType(jakarta.servlet.Filter.class, true, true).length;
			int regs = ctx.getBeanNamesForType(org.springframework.boot.web.servlet.FilterRegistrationBean.class, true, false).length;
			int chains = 0;
			try {
				chains = ctx.getBeanNamesForType(Class.forName("org.springframework.security.web.SecurityFilterChain"), true, false).length;
			}
			catch (Throwable ignored) {
			}
			System.out.println("CENSUS filters ctx#" + id + " getBeanNamesForType(Filter.class, includeNonSingletons=true, allowEagerInit=false)="
					+ filters + " getBeanNamesForType(Filter.class, true, allowEagerInit=true)=" + filtersEager);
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
			if (ws != null) {
				int port = (Integer) ws.getClass().getMethod("getPort").invoke(ws);
				List<String> mine = rawPorts().stream().filter(a -> a.endsWith(":" + port)).toList();
				System.out.println("CENSUS bind ctx#" + id + " the web server's own port among the fork's listeners (matched before masking): "
						+ (mine.isEmpty() ? "NO" : "yes " + mine.stream().map(a -> a.replaceAll(":\\d+$", ":<port>")).toList()));
			}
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

	private static final java.util.Set<String> OUT = new java.util.TreeSet<>();
	private static final AtomicInteger SAMPLES = new AtomicInteger();
	private static int classSamples;

	// loopback in every spelling lsof prints: 127.x, [::1], an IPv4-mapped [::ffff:127.x] / [::127.x], localhost
	static boolean loopback(String host) {
		return host.matches("\\[?(::(ffff:)?)?127\\.\\d+\\.\\d+\\.\\d+\\]?") || host.equals("[::1]") || host.equals("localhost");
	}

	// one sample: every socket of THIS pid (lsof -i: TCP and UDP) that has a remote end; a remote host other than loopback is outbound
	private static void sample() {
		if (!Boolean.getBoolean("census.outbound")) {
			return;
		}
		SAMPLES.incrementAndGet();
		classSamples++;
		for (String l : run("lsof", "-nP", "-a", "-p", String.valueOf(PID), "-i").lines().skip(1).toList()) {
			int a = l.indexOf("->");
			if (a < 0 || l.contains("(LISTEN)")) {
				continue;
			}
			String remote = l.substring(a + 2).replaceAll(" \\(.*\\)$", "").trim();
			String host = remote.substring(0, Math.max(0, remote.lastIndexOf(':')));
			boolean loop = loopback(host);
			String proto = l.contains(" UDP ") ? "UDP" : "TCP";
			if (!loop && OUT.add(PID + " " + proto + " " + remote)) {
				System.out.println("CENSUS outbound-new pid=" + PID + " " + proto + " -> " + remote);
			}
		}
	}

	@Override
	public void beforeTestMethod(TestContext tc) {
		sample();
	}

	@Override
	public void afterTestMethod(TestContext tc) {
		sample();
	}

	@Override
	public void afterTestClass(TestContext tc) {
		System.out.println("CENSUS after-class " + tc.getTestClass().getName() + " " + stats());
		if (Boolean.getBoolean("census.outbound")) {
			sample();
			System.out.println("CENSUS outbound class=" + tc.getTestClass().getName() + " samples=" + classSamples + " (fork so far "
					+ SAMPLES.get() + ") distinct non-loopback remote ends (per pid, fork so far)=" + OUT.size() + " sampler-pid=" + PID);
			classSamples = 0;
		}
		if (Boolean.getBoolean("census.threads")) {
			try {
				File f = File.createTempFile("census-rest-", ".json");
				f.delete();
				run("jcmd", String.valueOf(PID), "Thread.dump_to_file", "-format=json", f.getAbsolutePath());
				String j = Files.readString(f.toPath());
				System.out.println("CENSUS rest after " + tc.getTestClass().getName() + " virtual=" + count(j, "\"virtual\": true"));
				f.delete();
			}
			catch (Throwable ex) {
				System.out.println("CENSUS rest after " + tc.getTestClass().getName() + " ? " + ex);
			}
		}
	}

}
