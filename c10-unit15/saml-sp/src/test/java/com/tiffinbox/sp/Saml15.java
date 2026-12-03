package com.tiffinbox.sp;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.nio.file.attribute.PosixFilePermissions;
import java.util.ArrayList;
import java.util.Base64;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.regex.Matcher;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

/**
 * Test support for the unit 15 tests: a browser-like client (one cookie jar per session, redirects followed by hand) that walks the SAML
 * flow between this service provider (127.0.0.1:21540) and the local identity provider (Keycloak, 127.0.0.1:21545).
 * Run values (passwords, SAML messages, cookies) are read from / written to the run's secrets folder ({@code U15_SECRETS}, made by
 * ../harness at start, mode 600) and never printed: the capture lines this class writes hold statuses, counts and names only.
 */
final class Saml15 {

    static final String SP = "http://127.0.0.1:21540";
    static final String KC = "http://127.0.0.1:21545";
    static final String SP_ENTITY = SP + "/saml2/service-provider-metadata/keycloak";
    static final String ACS = SP + "/login/saml2/sso/keycloak";

    static final HttpClient HTTP = HttpClient.newBuilder().followRedirects(HttpClient.Redirect.NEVER).build();
    static final AtomicInteger SEQ = new AtomicInteger();

    static Path secrets() {
        String s = System.getenv("U15_SECRETS");
        if (s == null || !Files.isDirectory(Path.of(s))) {
            throw new IllegalStateException("U15_SECRETS must name the run's secrets folder (start the identity provider with ../harness first)");
        }
        return Path.of(s);
    }

    static String read(String rel) {
        try { return Files.readString(secrets().resolve(rel)).strip(); } catch (IOException e) { throw new IllegalStateException(e); }
    }

    /** Keeps a run value in the secrets folder (600) so the secrets scan can look for it in every capture; never printed. */
    static void keep(String kind, String value) {
        try {
            Path d = secrets().resolve("flows");
            Files.createDirectories(d);
            Path f = d.resolve(String.format("%d-%03d-%s", ProcessHandle.current().pid(), SEQ.incrementAndGet(), kind));
            Files.writeString(f, value, StandardOpenOption.CREATE_NEW);
            Files.setPosixFilePermissions(f, PosixFilePermissions.fromString("rw-------"));
        } catch (IOException e) { throw new IllegalStateException(e); }
    }

    /** One capture line (shape only) into {@code U15_CAPTURE}, when set. */
    static void cap(String line) {
        String c = System.getenv("U15_CAPTURE");
        if (c == null) return;
        try {
            Files.writeString(Path.of(c), line + "\n", StandardOpenOption.CREATE, StandardOpenOption.APPEND);
        } catch (IOException e) { throw new IllegalStateException(e); }
    }

    record Resp(int status, String location, String body) {
        String path() { return location == null ? "-" : location.replaceFirst("^" + Pattern.quote(SP), ""); }
    }

    /** One browser session: its own cookie jar (name → value per port), cookie flags ignored as a test client may. */
    static final class Session {
        final Map<String, String> jar = new LinkedHashMap<>();

        Resp get(String url) { return send(HttpRequest.newBuilder(URI.create(url)).GET(), url); }

        Resp post(String url, Map<String, String> form) {
            String body = form.entrySet().stream()
                    .map(e -> URLEncoder.encode(e.getKey(), StandardCharsets.UTF_8) + "=" + URLEncoder.encode(e.getValue(), StandardCharsets.UTF_8))
                    .collect(Collectors.joining("&"));
            return send(HttpRequest.newBuilder(URI.create(url)).header("Content-Type", "application/x-www-form-urlencoded")
                    .POST(HttpRequest.BodyPublishers.ofString(body)), url);
        }

        /** GET-follows 30x answers (as a browser does after a form POST), at most 5. */
        Resp follow(Resp r) {
            for (int i = 0; i < 5 && r.status() / 100 == 3 && r.location() != null; i++) r = get(r.location());
            return r;
        }

        private Resp send(HttpRequest.Builder b, String url) {
            String host = URI.create(url).getPort() + "";
            String cookies = jar.entrySet().stream().filter(e -> e.getKey().startsWith(host + "|"))
                    .map(e -> e.getKey().substring(host.length() + 1) + "=" + e.getValue()).collect(Collectors.joining("; "));
            if (!cookies.isEmpty()) b.header("Cookie", cookies);
            try {
                HttpResponse<String> r = HTTP.send(b.build(), HttpResponse.BodyHandlers.ofString());
                for (String sc : r.headers().allValues("set-cookie")) {
                    String nv = sc.split(";", 2)[0];
                    int eq = nv.indexOf('=');
                    if (eq > 0) {
                        String v = nv.substring(eq + 1);
                        if (v.isEmpty()) jar.remove(host + "|" + nv.substring(0, eq));
                        else { jar.put(host + "|" + nv.substring(0, eq), v); if (v.length() >= 6) keep("cookie.txt", v); }
                    }
                }
                String loc = r.headers().firstValue("location").orElse(null);
                if (loc != null && loc.startsWith("/")) loc = url.replaceFirst("^(https?://[^/]+).*", "$1") + loc;
                return new Resp(r.statusCode(), loc, r.body());
            } catch (IOException | InterruptedException e) {
                throw new IllegalStateException("request failed: " + url.replaceAll("\\?.*", "?…"), e);
            }
        }
    }

    static String find(String re, String s) {
        Matcher m = Pattern.compile(re, Pattern.DOTALL).matcher(s);
        return m.find() ? unescape(m.group(1)) : null;
    }

    static String unescape(String s) {
        return s.replace("&#x3a;", ":").replace("&#x2f;", "/").replace("&#x3d;", "=").replace("&#x2b;", "+").replace("&#43;", "+")
                .replace("&#61;", "=").replace("&quot;", "\"").replace("&lt;", "<").replace("&gt;", ">").replace("&amp;", "&");
    }

    static String b64decode(String b64) { return new String(Base64.getMimeDecoder().decode(b64), StandardCharsets.UTF_8); }

    static String b64(String xml) { return Base64.getEncoder().encodeToString(xml.getBytes(StandardCharsets.UTF_8)); }

    /** An AuthnRequest as the SP sent it, in the session that saved it. */
    record Request(String action, String samlRequest, String relayState, String xml) {
        String id() { return find(" ID=\"([^\"]+)\"", xml); }
    }

    /** A SAMLResponse as the IdP's auto-submit page carried it. */
    record Response(String samlResponse, String relayState, String xml) {
        String inResponseTo() { return find("InResponseTo=\"([^\"]+)\"", xml); }
        Response withXml(String changed) { return new Response(b64(changed), relayState, changed); }
    }

    /** GET / unauthenticated → the SP's redirect → the auto-submit page carrying the signed AuthnRequest. */
    static Request spStart(Session sp) {
        Resp r1 = sp.get(SP + "/");
        if (r1.status() != 302) throw new AssertionError("GET / expected 302, got " + r1.status());
        Resp r2 = sp.get(r1.location());
        String action = find("<form[^>]*action=\"([^\"]+)\"", r2.body());
        String req = find("name=\"SAMLRequest\"[^>]*value=\"([^\"]+)\"", r2.body());
        String rs = find("name=\"RelayState\"[^>]*value=\"([^\"]*)\"", r2.body());
        if (req == null) throw new AssertionError("no SAMLRequest on the SP's page (status " + r2.status() + ")");
        String xml = b64decode(req);
        keep("authnrequest.xml", xml);
        return new Request(action, req, rs == null ? "" : rs, xml);
    }

    /** POSTs a request to the IdP in a fresh IdP session; returns the page the IdP answers with (after its redirects). */
    static Resp idpReceive(Session kc, String action, String samlRequest, String relayState) {
        Map<String, String> f = new LinkedHashMap<>();
        f.put("SAMLRequest", samlRequest);
        f.put("RelayState", relayState);
        return kc.follow(kc.post(action, f));
    }

    /** Asha signs in on the IdP's own form (the password from the run's 600 file); returns the SAMLResponse the IdP's page carries. */
    static Response idpSignIn(Session kc, Resp loginPage) {
        String action = find("<form[^>]*id=\"kc-form-login\"[^>]*action=\"([^\"]+)\"", loginPage.body());
        if (action == null) throw new AssertionError("no sign-in form on the IdP's page (status " + loginPage.status() + ")");
        Map<String, String> f = new LinkedHashMap<>();
        f.put("username", "asha");
        f.put("password", read("kc/asha-pw"));
        f.put("credentialId", "");
        Resp after = kc.follow(kc.post(action, f));
        String resp = find("name=\"SAMLResponse\"[^>]*value=\"([^\"]+)\"", after.body());
        String rs = find("name=\"RelayState\"[^>]*value=\"([^\"]*)\"", after.body());
        if (resp == null) throw new AssertionError("no SAMLResponse on the IdP's page after sign-in (status " + after.status() + ")");
        String xml = b64decode(resp);
        keep("response.xml", xml);
        return new Response(resp, rs == null ? "" : rs, xml);
    }

    /** SP-initiated: the request this SP session saved, answered by the IdP. */
    static Response answer(Request req) {
        Session kc = new Session();
        return idpSignIn(kc, idpReceive(kc, req.action(), req.samlRequest(), req.relayState()));
    }

    /** IdP-initiated (unsolicited) for the Keycloak client whose IdP-initiated name is given. */
    static Response unsolicited(String clientName) {
        Session kc = new Session();
        return idpSignIn(kc, kc.follow(kc.get(KC + "/realms/tiffinbox/protocol/saml/clients/" + clientName)));
    }

    /** What the SP did with a response: the ACS answer, then GET /. */
    record Outcome(int acs, String acsPath, int me, String who) {
        boolean signedIn() { return me == 200 && who.contains("name=asha"); }
        String line() {
            return "POST ACS -> " + acs + " " + acsPath + " · GET / -> " + me + (signedIn() ? " " + who.strip().replace('\n', ' ') : "");
        }
    }

    static Outcome post(Session sp, Response r) {
        Map<String, String> f = new LinkedHashMap<>();
        f.put("SAMLResponse", r.samlResponse());
        f.put("RelayState", r.relayState());
        Resp acs = sp.post(ACS, f);
        Resp me = sp.get(SP + "/");
        String who = me.status() == 200 ? me.body().replaceAll("issuedAt=[0-9T:.Z-]+", "issuedAt=<instant>") : "";
        return new Outcome(acs.status(), acs.path(), me.status(), who);
    }

    /** The response's shape: counts and names, never a value. */
    static String shape(Response r, Request... asked) {
        String x = r.xml();
        List<String> out = new ArrayList<>();
        out.add("base64 " + r.samlResponse().length() + " chars -> " + x.getBytes(StandardCharsets.UTF_8).length + " B");
        out.add("Issuer " + find("<(?:\\w+:)?Issuer[^>]*>([^<]+)<", x));
        out.add("signatures " + count("<(?:\\w+:)?Signature[ >]", x));
        out.add("NameID " + find("<(?:\\w+:)?NameID[^>]*>([^<]+)<", x) + " (" + find("NameID[^>]*Format=\"[^\"]*:([^\":]+)\"", x) + ")");
        out.add("Audience " + find("<(?:\\w+:)?Audience>([^<]+)<", x));
        out.add("AuthnStatement " + x.contains("AuthnStatement") + " · SessionIndex " + x.contains("SessionIndex="));
        String irt = r.inResponseTo();
        out.add("InResponseTo " + (irt == null ? "absent" : "present"));
        for (Request q : asked) out.add("InResponseTo = that request's ID: " + (irt != null && irt.equals(q.id())));
        return String.join(" · ", out);
    }

    static int count(String re, String s) {
        Matcher m = Pattern.compile(re).matcher(s);
        int n = 0;
        while (m.find()) n++;
        return n;
    }

    /** Sets one attribute of a Keycloak client by its admin REST API (the admin password from the run's 600 file); returns the PUT status. */
    static int setClientAttribute(String clientId, String attr, String value) {
        Session admin = new Session();
        Map<String, String> f = new LinkedHashMap<>();
        f.put("client_id", "admin-cli");
        f.put("username", "c10admin");
        f.put("password", read("kc/admin-pw"));
        f.put("grant_type", "password");
        String token = find("\"access_token\":\"([^\"]+)\"", admin.post(KC + "/realms/master/protocol/openid-connect/token", f).body());
        keep("token.txt", token);
        String q = KC + "/admin/realms/tiffinbox/clients?clientId=" + URLEncoder.encode(clientId, StandardCharsets.UTF_8);
        try {
            String list = HTTP.send(HttpRequest.newBuilder(URI.create(q)).header("Authorization", "Bearer " + token).GET().build(),
                    HttpResponse.BodyHandlers.ofString()).body();
            String json = list.strip().replaceFirst("^\\[", "").replaceFirst("]$", "");
            String id = find("^\\{\"id\":\"([^\"]+)\"", json);
            String key = "\"" + attr + "\":\"";
            int at = json.indexOf(key);
            if (id == null || at < 0) throw new AssertionError("client " + clientId + " or its attribute " + attr + " not found");
            int end = json.indexOf('"', at + key.length());
            String changed = json.substring(0, at + key.length()) + value + json.substring(end);
            return HTTP.send(HttpRequest.newBuilder(URI.create(KC + "/admin/realms/tiffinbox/clients/" + id))
                    .header("Authorization", "Bearer " + token).header("Content-Type", "application/json")
                    .PUT(HttpRequest.BodyPublishers.ofString(changed)).build(), HttpResponse.BodyHandlers.ofString()).statusCode();
        } catch (IOException | InterruptedException e) { throw new IllegalStateException(e); }
    }

    /** The SP log's refusal reason in a test's captured output, ids masked. */
    static String reason(String output) {
        String r = find("Authentication failed with provider OpenSaml5AuthenticationProvider since ([^\\n]+)", output);
        return r == null ? "(no reason logged)" : r.replaceAll("(ID_|ARQ|_)[0-9A-Za-z-]{16,}", "<id>")
                .replaceAll("[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}", "<uuid>").strip();
    }

    private Saml15() { }
}
