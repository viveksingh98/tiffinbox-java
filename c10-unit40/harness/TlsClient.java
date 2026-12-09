// S6 probe 2026-12-08 (unit 40's JDK-client rows) - the probe's harness. The JDK's own java.net.http.HttpClient asks URL twice: (1) with the
// JDK's default trust store; (2) trusting ONLY the run's certificate (PEM, loaded into an in-memory KeyStore). Prints the status and HTTP version,
// or the exception's class and message (first 160 chars). usage: java TlsClient.java URL CERT_PEM
import java.io.FileInputStream; import java.net.URI; import java.net.http.*; import java.security.KeyStore; import java.security.cert.*;
import javax.net.ssl.*;
public class TlsClient {
    static void ask(String label, HttpClient c, String url) {
        try {
            HttpResponse<Void> r = c.send(HttpRequest.newBuilder(URI.create(url)).GET().build(), HttpResponse.BodyHandlers.discarding());
            System.out.println("   JDK HttpClient, " + label + " -> " + r.statusCode() + " " + r.version());
        } catch (Exception e) {
            Throwable t = e; while (t.getCause() != null && t.getCause() != t) t = t.getCause();
            String m = String.valueOf(e.getMessage()); String d = String.valueOf(t.getMessage());
            System.out.println("   JDK HttpClient, " + label + " -> " + e.getClass().getName() + ": " + m.substring(0, Math.min(160, m.length()))
                + " · deepest: " + t.getClass().getName() + ": " + d.substring(0, Math.min(160, d.length())));
        }
    }
    public static void main(String[] a) throws Exception {
        ask("the JDK's default trust store", HttpClient.newHttpClient(), a[0]);
        KeyStore ks = KeyStore.getInstance(KeyStore.getDefaultType()); ks.load(null, null);
        try (FileInputStream in = new FileInputStream(a[1])) { ks.setCertificateEntry("run", CertificateFactory.getInstance("X.509").generateCertificate(in)); }
        TrustManagerFactory tmf = TrustManagerFactory.getInstance(TrustManagerFactory.getDefaultAlgorithm()); tmf.init(ks);
        SSLContext ctx = SSLContext.getInstance("TLS"); ctx.init(null, tmf.getTrustManagers(), null);
        ask("trusting only this run's certificate", HttpClient.newBuilder().sslContext(ctx).build(), a[0]);
    }
}
