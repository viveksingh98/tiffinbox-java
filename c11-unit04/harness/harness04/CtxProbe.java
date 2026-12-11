package harness04;

import java.util.IdentityHashMap;
import java.util.Map;
import org.springframework.context.ApplicationContext;
import org.springframework.core.Ordered;
import org.springframework.core.env.Environment;
import org.springframework.test.context.TestContext;
import org.springframework.test.context.TestExecutionListener;

/**
 * HARNESS (Course 11 unit 04 evidence) - never in the anchor; OUTSIDE com.tiffinbox (S11.21). Per test class, the context it ran in
 * (numbered by first appearance, NEW or reused), and what that context's environment and bean factory say: tiffinbox.cooks, the two
 * harness properties probe.local / probe.testyaml, and whether the harness beans probeTopBean / probeNestedBean are in it. ONE
 * definition for every line: cooks = env.getProperty("tiffinbox.cooks"); top / nested = ctx.containsBean(name).
 */
public class CtxProbe implements TestExecutionListener, Ordered {
	private static final Map<ApplicationContext, Integer> SEEN = new IdentityHashMap<>();

	@Override
	public int getOrder() {
		return Ordered.LOWEST_PRECEDENCE;
	}

	@Override
	public void prepareTestInstance(TestContext tc) {
		String k = tc.getTestClass().getName().replaceFirst("^.*\\.", "");
		if (tc.getTestClass().getEnclosingClass() != null) {
			k = tc.getTestClass().getEnclosingClass().getSimpleName() + "." + tc.getTestClass().getSimpleName();
		}
		ApplicationContext ctx;
		try {
			ctx = tc.getApplicationContext();
		}
		catch (RuntimeException ex) {
			System.out.println("U04CTX class=" + k + " context=FAILED cause=" + ex.getClass().getSimpleName());
			return;
		}
		boolean fresh = !SEEN.containsKey(ctx);
		if (fresh) {
			SEEN.put(ctx, SEEN.size() + 1);
		}
		Environment env = ctx.getEnvironment();
		System.out.println("U04CTX class=" + k + " ctx#" + SEEN.get(ctx) + (fresh ? " NEW" : " reused") + " cooks="
				+ env.getProperty("tiffinbox.cooks") + " probe.local=" + env.getProperty("probe.local") + " probe.testyaml="
				+ env.getProperty("probe.testyaml") + " probeTopBean=" + ctx.containsBean("probeTopBean") + " probeNestedBean="
				+ ctx.containsBean("probeNestedBean"));
	}
}
