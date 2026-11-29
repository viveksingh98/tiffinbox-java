// Course 9 unit 25's harness caller (never shipped, never in a jar or a module): the GENERATED client (tiffinbox-client's ApiApi and
// CustomersApi, spring-http-interface) calling a running TiffinBox, run by the JDK's source launcher on the client module's own test
// class path plus the tree's client classes. The pause call is found by REFLECTION, so one caller compiles against either state of the
// contract: the shipped add1(name, days) (no key parameter) or the regenerated add1(name, days, key). "The harness's interceptor" (a
// RestClient request interceptor reading a ThreadLocal) is the only way a key reaches the shipped add1, and it is labelled on every line.
// Every output line it means for the receipts starts "GEN ". Keys are minted here (UUIDs) and masked by the receipts. It binds no port.
import com.tiffinbox.client.api.ApiApi;
import com.tiffinbox.client.api.CustomersApi;
import com.tiffinbox.client.model.Customer;
import com.tiffinbox.client.model.OrderPage;
import java.lang.reflect.Field;
import java.lang.reflect.InvocationTargetException;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.atomic.AtomicInteger;
import org.springframework.context.annotation.AnnotationConfigApplicationContext;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.ResponseEntity;
import org.springframework.resilience.annotation.EnableResilientMethods;
import org.springframework.resilience.annotation.Retryable;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.client.support.RestClientAdapter;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;

public class Gen25 {

    static final ThreadLocal<String> KEY = new ThreadLocal<>();   // the harness's interceptor: the value it writes, exactly
    static final ThreadLocal<String> INM = new ThreadLocal<>();
    static final List<String> SENT = new ArrayList<>();
    static ApiApi API;
    static String RUN = "the default run";
    static Method ADD;

    static RestClient client(String base) {
        return RestClient.builder().baseUrl(base).requestInterceptor((req, body, ex) -> {
            if (KEY.get() != null) req.getHeaders().set("Idempotency-Key", KEY.get());
            if (INM.get() != null) req.getHeaders().set("If-None-Match", INM.get());
            synchronized (SENT) {
                SENT.add(req.getMethod() + " " + req.getURI().getRawPath() + (req.getURI().getRawQuery() == null ? "" : "?" + req.getURI().getRawQuery())
                        + " key=" + req.getHeaders().getFirst("Idempotency-Key"));
            }
            return ex.execute(req, body);
        }).build();
    }

    static <T> T api(RestClient rc, Class<T> c) {
        return HttpServiceProxyFactory.builderFor(RestClientAdapter.create(rc)).build().createClient(c);
    }

    static String err(Throwable t) {
        if (t instanceof InvocationTargetException i) t = i.getCause();
        if (t instanceof RestClientResponseException r) {
            String b = r.getResponseBodyAsString().replace('\n', ' ');
            String type = b.replaceAll(".*\"type\":\"([^\"]*)\".*", "$1");
            return r.getClass().getSimpleName() + " status " + r.getStatusCode().value() + " Content-Type " + r.getResponseHeaders().getFirst("Content-Type")
                    + " type " + (type.equals(b) ? "-" : type);
        }
        return t.getClass().getName() + ": " + t.getMessage();
    }

    /** The pause call through the generated method: the shipped two-parameter form, or the regenerated one with the key. */
    @SuppressWarnings("unchecked")
    static ResponseEntity<Map<String, Object>> add(String name, int days, String key) throws Exception {
        if (ADD.getParameterCount() == 2) return (ResponseEntity<Map<String, Object>>) ADD.invoke(API, name, days);
        return (ResponseEntity<Map<String, Object>>) ADD.invoke(API, name, days, key);
    }

    static String ok(ResponseEntity<Map<String, Object>> r) {
        Map<String, Object> b = r.getBody();
        return r.getStatusCode().value() + " · pause id " + (b == null ? "-" : b.get("id")) + " customer " + (b == null ? "-" : b.get("customer"))
                + " days " + (b == null ? "-" : b.get("days")) + " · Location " + r.getHeaders().getFirst("Location").replaceAll("127\\.0\\.0\\.1:\\d+", "127.0.0.1:<port>");
    }

    /** The retried caller (a bean, so @Retryable's proxy runs): POST the pause, then a later call in the same method that fails. */
    public static class PauseCaller {
        final AtomicInteger attempts = new AtomicInteger();
        static String OUTSIDE;   // static: the proxy and its target share it (a field set on the proxy never reaches the target)
        public int attempts() { return attempts.get(); }
        public void reset() { attempts.set(0); }

        @Retryable(maxRetries = 2, delay = 10, includes = HttpClientErrorException.class)
        public Object pauseThenLaterCall(String name, boolean mintInside) throws Exception {
            attempts.incrementAndGet();
            String key = mintInside ? "\"c9u25-inside-" + UUID.randomUUID() + "\"" : OUTSIDE;
            boolean param = ADD.getParameterCount() == 3;
            if (!param) KEY.set(key);
            ResponseEntity<Map<String, Object>> r = add(name, 1, key);
            if (!param) KEY.remove();
            System.out.println("GEN [" + RUN + "] retry attempt " + attempts.get() + " key " + key + (param ? " (the parameter)" : " (the harness's interceptor)") + " -> " + ok(r));
            API.one("Nobody");   // the harness's lost reply: a later call in the same method fails (404) -> retried
            return r.getBody();
        }
    }

    @Configuration(proxyBeanMethods = false)
    @EnableResilientMethods
    static class Wiring {
        @Bean PauseCaller pauseCaller() { return new PauseCaller(); }
    }

    public static void main(String[] a) throws Exception {
        String base = a[0], mode = a[1];
        RestClient rc = client(base);
        API = api(rc, ApiApi.class);
        CustomersApi old = api(rc, CustomersApi.class);
        for (Method m : ApiApi.class.getMethods()) if (m.getName().equals("add1")) ADD = m;
        Object f = field(rc, "clientRequestFactory");
        System.out.println("GEN caller " + ApiApi.class.getName() + " (generated, spring-http-interface) · factory " + f.getClass().getName()
                + " · httpclient5 " + present("org.apache.hc.client5.http.classic.HttpClient") + " · add1's parameters: " + ADD.getParameterCount()
                + " (" + java.util.Arrays.toString(ADD.getParameterTypes()).replace("class java.lang.", "") + ")");
        String run = System.getProperty("gen.run", "the default run"); RUN = run;
        if (mode.equals("client")) {
            ResponseEntity<Customer> one = API.one("Ravi");
            Customer c = one.getBody();
            System.out.println("GEN [" + run + "] one(Ravi) -> " + one.getStatusCode().value() + " " + c.getName() + "/" + c.getMealsPerDay() + "/" + c.getPricePerMeal() + "/" + c.getMealType() + " ETag " + one.getHeaders().getETag());
            INM.set(one.getHeaders().getETag());
            try {
                ResponseEntity<Customer> nm = API.one("Ravi");
                System.out.println("GEN [" + run + "] one(Ravi) with If-None-Match " + INM.get() + " (the harness's interceptor) -> " + nm.getStatusCode().value() + " as a status · body " + nm.getBody());
            } catch (Exception e) {
                System.out.println("GEN [" + run + "] one(Ravi) with If-None-Match -> " + err(e));
            } finally { INM.remove(); }
            ResponseEntity<List<Customer>> list = API.customerFields(null);
            System.out.println("GEN [" + run + "] customerFields(null) -> " + list.getStatusCode().value() + " · " + list.getBody().size() + " customers");
            ResponseEntity<OrderPage> p1 = API.orderPage("newest", null, 2, null);
            System.out.println("GEN [" + run + "] orderPage(newest, size 2) -> " + p1.getStatusCode().value() + " · items " + p1.getBody().getItems().size() + " · next present " + (p1.getBody().getNext() != null));
            ResponseEntity<OrderPage> p2 = API.orderPage("newest", null, 2, p1.getBody().getNext());
            System.out.println("GEN [" + run + "] orderPage(newest, size 2, the cursor) -> " + p2.getStatusCode().value() + " · items " + p2.getBody().getItems().size()
                    + " · differ from page 1: " + !String.valueOf(p2.getBody().getItems()).equals(String.valueOf(p1.getBody().getItems())));
            try {
                API.orderPage("oldest", null, 2, p1.getBody().getNext());
                System.out.println("GEN [" + run + "] orderPage(oldest, the newest cursor) -> no exception");
            } catch (Exception e) { System.out.println("GEN [" + run + "] orderPage(oldest, the newest cursor) -> " + err(e)); }
            try {
                old.customer("Ravi");
                System.out.println("GEN [" + run + "] CustomersApi.customer(Ravi) -> no exception");
            } catch (Exception e) { System.out.println("GEN [" + run + "] CustomersApi.customer(Ravi) (the retired route) -> " + err(e) + (e instanceof HttpClientErrorException.Gone ? " · Gone" : "")); }
        } else if (mode.equals("keyed")) {
            String k = "\"c9u25-" + UUID.randomUUID() + "\"";
            boolean param = ADD.getParameterCount() == 3;
            String how = param ? "the regenerated add1(name, days, key), the quoted key as the parameter" : "the shipped add1(name, days)";
            if (!param) {
                try { System.out.println("GEN [" + run + "] add1(Meera, 1) " + how + ", no key -> " + ok(add("Meera", 1, null))); }
                catch (Exception e) { System.out.println("GEN [" + run + "] add1(Meera, 1) " + how + ", no key -> " + err(e)); }
                String u = "c9u25-" + UUID.randomUUID();
                KEY.set(u);
                try { System.out.println("GEN [" + run + "] add1(Meera, 1) the key UNQUOTED by the harness's interceptor (the refusal, filed) -> " + ok(add("Meera", 1, null))); }
                catch (Exception e) { System.out.println("GEN [" + run + "] add1(Meera, 1) the key UNQUOTED by the harness's interceptor (the refusal, filed) -> " + err(e)); }
                KEY.set(k);
                how = "the shipped add1(name, days), the quoted key by the harness's interceptor";
            }
            ResponseEntity<Map<String, Object>> r1 = add("Meera", 1, k), r2 = add("Meera", 1, k);
            System.out.println("GEN [" + run + "] add1(Meera, 1) " + how + " #1 -> " + ok(r1));
            System.out.println("GEN [" + run + "] add1(Meera, 1) " + how + " #2 (the same key) -> " + ok(r2) + " · the same body and Location: " + (String.valueOf(r1.getBody()).equals(String.valueOf(r2.getBody())) && String.valueOf(r1.getHeaders().getLocation()).equals(String.valueOf(r2.getHeaders().getLocation()))));
            try { System.out.println("GEN [" + run + "] add1(Meera, 2) the same key, another request -> " + ok(add("Meera", 2, k))); }
            catch (Exception e) { System.out.println("GEN [" + run + "] add1(Meera, 2) the same key, another request -> " + err(e)); }
            KEY.remove();
            if (param) {
                int before; synchronized (SENT) { before = SENT.size(); }
                try { add("Meera", 1, null); System.out.println("GEN [" + run + "] add1(Meera, 1, null) -> no exception"); }
                catch (Exception e) { int now; synchronized (SENT) { now = SENT.size(); }
                    Throwable t = e instanceof InvocationTargetException i ? i.getCause() : e;
                    System.out.println("GEN [" + run + "] add1(Meera, 1, null) -> " + t.getClass().getName() + ": " + t.getMessage() + " · requests sent by it: " + (now - before)); }
            }
            Wiring w = null;
            try (AnnotationConfigApplicationContext ctx = new AnnotationConfigApplicationContext(Wiring.class)) {
                PauseCaller pc = ctx.getBean(PauseCaller.class);
                System.out.println("GEN [" + run + "] retry: Framework 7's core @Retryable(maxRetries = 2) on " + pc.getClass().getSuperclass().getSimpleName() + " (proxied: " + pc.getClass().getName().contains("$$") + ")");
                PauseCaller.OUTSIDE = "\"c9u25-retry-" + UUID.randomUUID() + "\"";   // minted ONCE, outside the retried method
                try { pc.pauseThenLaterCall("Sunil", false); } catch (Exception e) { System.out.println("GEN [" + run + "] retry (the key minted once, outside) ended: " + err(e) + " · attempts " + pc.attempts()); }
                pc.reset();
                try { pc.pauseThenLaterCall("Priya", true); } catch (Exception e) { System.out.println("GEN [" + run + "] retry (the control: a key minted inside, per attempt) ended: " + err(e) + " · attempts " + pc.attempts()); }
            }
        } else if (mode.equals("exercise")) {
            boolean param = ADD.getParameterCount() == 3;
            String k = System.getProperty("gen.keyform", "quoted").equals("bare") ? "c9u25-ex-" + UUID.randomUUID() : "\"c9u25-ex-" + UUID.randomUUID() + "\"";
            String kf = k.startsWith("\"") ? "one QUOTED key" : "one key sent BARE";
            try { System.out.println("GEN exercise " + (param ? "the regenerated add1(name, days, key) with " + kf : "the generated add1(name, days)") + " -> " + ok(add("Meera", 1, k))); }
            catch (Exception e) { System.out.println("GEN exercise " + (param ? "the regenerated add1(name, days, key) with " + kf : "the generated add1(name, days)") + " -> " + err(e)); }
        }
        synchronized (SENT) {
            System.out.println("GEN sent " + SENT.size() + " requests");
            SENT.forEach(s -> System.out.println("GEN   " + s));
        }
    }

    static boolean present(String cn) {
        try { Class.forName(cn); return true; } catch (ClassNotFoundException e) { return false; }
    }

    static Object field(Object o, String name) throws Exception {
        for (Class<?> c = o.getClass(); c != null; c = c.getSuperclass()) {
            try { Field f = c.getDeclaredField(name); f.setAccessible(true); return f.get(o); } catch (NoSuchFieldException e) { }
        }
        throw new NoSuchFieldException(name);
    }
}
