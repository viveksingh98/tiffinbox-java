package ev16h;

import static ev16h.Lines.field;
import static ev16h.Lines.keys;
import static ev16h.Lines.row;
import static ev16h.Lines.say;

import java.net.ConnectException;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.time.Duration;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;
import com.tiffinbox.client.api.ApiApi;
import org.junit.jupiter.api.Test;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.support.RestClientAdapter;
import org.springframework.web.service.invoker.HttpServiceProxyFactory;

/**
 * Course 11 unit 16 harness (package ev16h, outside com.tiffinbox - S11.39): the loopback server - the JDK's com.sun.net.httpserver.HttpServer,
 * bound on 127.0.0.1 with port 0 (the JDK picks the port; it is read back and printed masked), stopped in finally. The same situations as the
 * mock server's rows, through a real socket, and what this side saw. The client's read limit and the server's hold are harness literals; their
 * values are never printed.
 */
class LoopbackServerTest {

    static final String RAVI = MockServerTest.RAVI;
    private static final Duration READ_LIMIT = Duration.ofMillis(500);
    private static final long HOLD = 2000L;
    private static final int FRESH = 30;

    static void answer(HttpExchange ex, int status, String body) throws java.io.IOException {
        byte[] b = body.getBytes(StandardCharsets.UTF_8);
        ex.getResponseHeaders().add("Content-Type", "application/json");
        ex.sendResponseHeaders(status, b.length);
        ex.getResponseBody().write(b);
        ex.close();
    }

    /** The loopback server, bound by the JDK on 127.0.0.1 with port 0; answers per customer name. */
    static HttpServer start() throws java.io.IOException {
        return start(true);
    }

    static HttpServer start(boolean journal) throws java.io.IOException {
        HttpServer http = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        http.createContext("/api/v1/customers/", ex -> {
            String name = ex.getRequestURI().getPath().substring("/api/v1/customers/".length());
            if (journal) say("S journal the loopback server saw " + ex.getRequestMethod() + " " + ex.getRequestURI() + " · " + keys(ex.getRequestHeaders()));
            switch (name) {
                case "Busy" -> {
                    ex.sendResponseHeaders(503, -1);
                    ex.close();
                }
                case "Broken" -> answer(ex, 200, "{\"name\":\"Ravi\",");
                case "Held" -> {
                    try {
                        Thread.sleep(HOLD);
                    } catch (InterruptedException e) {
                        Thread.currentThread().interrupt();
                    }
                    answer(ex, 200, RAVI);
                }
                default -> answer(ex, 200, RAVI);
            }
        });
        http.start();
        return http;
    }

    static JdkClientHttpRequestFactory factory() {
        var factory = new JdkClientHttpRequestFactory();
        factory.setReadTimeout(READ_LIMIT);
        return factory;
    }

    static ApiApi client(int port) {
        var factory = factory();
        RestClient rc = RestClient.builder().baseUrl("http://127.0.0.1:" + port).requestFactory(factory).build();
        say("S0 the loopback server's client: request factory " + field(rc, "clientRequestFactory").getClass().getName()
                + " · its HttpClient " + field(factory, "httpClient").getClass().getName() + " version " + ((java.net.http.HttpClient) field(factory, "httpClient")).version()
                + " · RestClient.builder() with no factory picks " + field(RestClient.builder().build(), "clientRequestFactory").getClass().getName()
                + " · from the jar " + new java.io.File(JdkClientHttpRequestFactory.class.getProtectionDomain().getCodeSource().getLocation().getPath()).getName());
        return HttpServiceProxyFactory.builderFor(RestClientAdapter.create(rc)).build().createClient(ApiApi.class);
    }

    static String present(String cls) {
        try {
            Class.forName(cls, false, LoopbackServerTest.class.getClassLoader());
            return "present";
        } catch (ClassNotFoundException e) {
            return "absent";
        }
    }

    @Test
    void theLoopbackServer() throws Exception {
        say("S0 JDK " + Runtime.version().feature() + " (" + System.getProperty("java.vendor") + ") · on this module's test class path: Apache HttpClient 5 "
                + present("org.apache.hc.client5.http.impl.classic.HttpClients") + " · Jetty client " + present("org.eclipse.jetty.client.HttpClient")
                + " · Reactor Netty " + present("reactor.netty.http.client.HttpClient"));
        HttpServer http = start();
        int port = http.getAddress().getPort();
        say("S0 the loopback server bound by the JDK on " + http.getAddress().getAddress().getHostAddress() + ":" + port
                + " (port 0 asked; a port above 0 read back " + (port > 0) + ")");
        try {
            ApiApi api = client(port);
            row("S1 the loopback server, the expected request", () -> {
                var a = api.one("Ravi");
                say("S1 the loopback server, the expected request :: answer " + a.getStatusCode().value() + " " + a.getBody().getName());
            });
            row("S2 the loopback server answers 503", () -> api.one("Busy"));
            row("S3 the loopback server answers a malformed body", () -> api.one("Broken"));
            row("S4 the loopback server holds the answer past the client's read limit", () -> api.one("Held"));
        } finally {
            http.stop(0);
        }
        String after;
        try (Socket s = new Socket("127.0.0.1", port)) {
            after = "a connection was ACCEPTED";
        } catch (ConnectException e) {
            after = "connection refused (" + e.getClass().getName() + ")";
        }
        say("S0 after stop(0) in finally, a connect to the same port: " + after);
    }

    /**
     * S4R: the S4 situation again, each time with a NEW loopback server and a NEW client (the exercise's shape), FRESH times. The class chain
     * is printed (it is what a test may assert); the words after the URL are counted on an EV16R line, which the receipt keeps
     * out of every hashed capture (the counts vary run to run: EV16a measured "Request cancelled" 29 and "get" 1 in 30).
     */
    @Test
    void theHeldAnswerOverFreshClients() throws Exception {
        java.util.TreeMap<String, Integer> chains = new java.util.TreeMap<>();
        java.util.TreeMap<String, Integer> words = new java.util.TreeMap<>();
        for (int i = 0; i < FRESH; i++) {
            HttpServer http = start(false);
            try {
                ApiApi api = HttpServiceProxyFactory.builderFor(RestClientAdapter.create(RestClient.builder()
                        .baseUrl("http://127.0.0.1:" + http.getAddress().getPort()).requestFactory(factory()).build())).build().createClient(ApiApi.class);
                api.one("Held");
                chains.merge("no exception", 1, Integer::sum);
            } catch (Throwable t) {
                StringBuilder chain = new StringBuilder();
                for (Throwable x = t; x != null; x = x.getCause()) {
                    chain.append(chain.length() == 0 ? "" : " > ").append(x.getClass().getName());
                }
                chains.merge(chain.toString(), 1, Integer::sum);
                String m = String.valueOf(t.getMessage());
                words.merge(m.substring(m.lastIndexOf("\": ") + 3), 1, Integer::sum);
            } finally {
                http.stop(0);
            }
        }
        say("S4R the loopback server holds the answer, " + FRESH + " fresh servers and clients: class chains " + chains.size() + " distinct: " + chains.keySet()
                + " · each word after the URL is one of [Request cancelled, get]: " + java.util.Set.of("Request cancelled", "get").containsAll(words.keySet()));
        System.out.println("EV16R the words after the URL, counted over " + FRESH + " fresh clients: " + words);
    }
}
