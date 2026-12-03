// ChromeWalk.java — Course 10 unit 15 (from the re-probe's continuation-3 copy, ports moved to the evidence band): the SP-initiated SAML login in SEALED headless Chrome, driven over the DevTools protocol (JDK only, no library).
// Usage: java ChromeWalk.java DEVTOOLS_PORT PASSWORD_FILE  (Chrome already started with --remote-debugging-port=DEVTOOLS_PORT)
// Prints only URLs (path level), page titles and the SP's "who signed in" text with instants masked; the password is read from a 600 file
// and handed to the page inside a script, never printed or put on a command line.
import java.net.URI;
import java.net.http.*;
import java.nio.file.*;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.regex.*;

public class ChromeWalk {
    static WebSocket ws; static final Map<Integer, CompletableFuture<String>> pending = new ConcurrentHashMap<>(); static final AtomicInteger ids = new AtomicInteger();
    static String q(String s) { StringBuilder b = new StringBuilder("\""); for (char c : s.toCharArray()) { if (c == '"' || c == '\\') b.append('\\'); if (c < 32) b.append(String.format("\\u%04x", (int) c)); else b.append(c); } return b.append('"').toString(); }
    static String call(String method, String params) throws Exception {
        int id = ids.incrementAndGet(); CompletableFuture<String> f = new CompletableFuture<>(); pending.put(id, f);
        ws.sendText("{\"id\":" + id + ",\"method\":\"" + method + "\",\"params\":" + params + "}", true).join();
        return f.get(20, TimeUnit.SECONDS);
    }
    static String eval(String js) throws Exception {
        String r = call("Runtime.evaluate", "{\"expression\":" + q(js) + ",\"returnByValue\":true}");
        Matcher m = Pattern.compile("\"value\":\"((?:[^\"\\\\]|\\\\.)*)\"").matcher(r);
        if (!m.find()) { Matcher b = Pattern.compile("\"value\":(true|false|null|-?\\d+)").matcher(r); return b.find() ? b.group(1) : ""; }
        return m.group(1).replace("\\n", "\n").replace("\\\"", "\"").replace("\\/", "/").replace("\\\\", "\\");
    }
    static String until(String js, String want, int secs) throws Exception {
        String v = ""; for (int i = 0; i < secs * 4; i++) { v = eval(js); if (v.contains(want)) return v; Thread.sleep(250); } return "TIMEOUT(" + v + ")";
    }
    static String path(String u) { return u.replaceAll("\\?.*", "?…"); }

    public static void main(String[] a) throws Exception {
        String port = a[0], pw = Files.readString(Path.of(a[1])).strip();
        HttpClient http = HttpClient.newHttpClient();
        String list = http.send(HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + "/json")).build(), HttpResponse.BodyHandlers.ofString()).body();
        Matcher m = Pattern.compile("\"type\": \"page\"[\\s\\S]*?\"webSocketDebuggerUrl\": \"([^\"]+)\"").matcher(list);
        if (!m.find()) { m = Pattern.compile("\"webSocketDebuggerUrl\": \"(ws://[^\"]+/page/[^\"]+)\"").matcher(list); m.find(); }
        StringBuilder buf = new StringBuilder();
        ws = http.newWebSocketBuilder().buildAsync(URI.create(m.group(1)), new WebSocket.Listener() {
            public CompletionStage<?> onText(WebSocket w, CharSequence d, boolean last) {
                buf.append(d); if (last) { String s = buf.toString(); buf.setLength(0);
                    Matcher im = Pattern.compile("^\\{\"id\":(\\d+)").matcher(s); if (im.find()) { var f = pending.remove(Integer.parseInt(im.group(1))); if (f != null) f.complete(s); } }
                w.request(1); return null; }
        }).join();
        call("Page.enable", "{}");
        call("Page.navigate", "{\"url\":\"http://127.0.0.1:21540/\"}");
        String login = until("document.getElementById('kc-form-login') ? location.href : ''", "21545", 20);
        System.out.println("1 navigate http://127.0.0.1:21540/ -> the IdP's sign-in page: " + path(login) + " | title: " + eval("document.title"));
        eval("document.getElementById('username').value='asha'; document.getElementById('password').value=" + q(pw) + "; document.getElementById('kc-form-login').submit(); 'sent'");
        System.out.println("2 the form submitted by the page (credentials from the 600 file)");
        String back = until("location.href.startsWith('http://127.0.0.1:21540/') && document.body && document.body.innerText.includes('authentication=') ? location.href : ''", "21540", 25);
        System.out.println("3 back at the SP: " + path(back));
        String body = eval("document.body.innerText").replaceAll("issuedAt=[0-9T:.Z-]+", "issuedAt=<instant>");
        for (String l : body.split("\n")) System.out.println("   " + l);
        try { call("Browser.close", "{}"); } catch (Exception e) { }
        System.exit(0);
    }
}
