"""chk40.py — c10-unit40's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk40.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
A check is a pattern (re.M) that must be found inside the section it names: from the line starting with the section's head up to the next
"== " or "-- Chrome " head (or the whole capture when the section is None). Its plant changes the last letter or digit of the FIRST match, so
the check must go red. (Engine = c10-unit39/harness/chk39.py's, sections changed to this unit's heads.) Also prints counts the README cites
(Chrome blocks, NetLog TCP connects OFF loopback 0) - counts, not checks."""
import re, sys

FLAGS = (r"^   launch flag \(i\): --ignore-certificate-errors-spki-list=<this run's key hash> \(trusts ONE key, not a trust store\)\n"
         r"   launch flag \(ii\): --host-resolver-rules='MAP tiffin\.test 127\.0\.0\.1, MAP \* ~NOTFOUND, EXCLUDE 127\.0\.0\.1, EXCLUDE localhost' with --proxy-bypass-list='localhost;127\.0\.0\.1;tiffin\.test' \(makes the name tiffin\.test reach this machine\)$")
STOP = (r"^    org\.springframework\.context\.ApplicationContextException: Failed to start bean 'webServerStartStop'\n"
        r"    Caused by: org\.springframework\.boot\.web\.server\.WebServerException: Unable to start embedded Tomcat server\n"
        r"    Caused by: java\.lang\.IllegalArgumentException: Connector \[Connector\[\"https-jsse-nio-127\.0\.0\.1-<port>\"\]\] failed to start\n"
        r"    Caused by: org\.apache\.catalina\.LifecycleException: Protocol handler start failed\n"
        r"    Caused by: java\.lang\.IllegalArgumentException: Error creating SSLContext\n"
        r"    Caused by: java\.security\.UnrecoverableKeyException: Get Key failed: Given final block not properly padded\. .*\n"
        r"    Caused by: javax\.crypto\.BadPaddingException: Given final block not properly padded\. .* used during decryption\.$")
def chrome_rows(tag):
    return [
        (f"{tag}: both launch flags printed", f"-- Chrome {tag}", FLAGS),
        (f"{tag}: http://localhost after the https visit -> 400 (no upgrade)", f"-- Chrome {tag}", r"^\[http-localhost-after\]   GET http://localhost:<port>/login -> 400$"),
        (f"{tag}: http://127.0.0.1 after the https visit -> 400 (no upgrade)", f"-- Chrome {tag}", r"^\[http-127-after\]   GET http://127\.0\.0\.1:<port>/login -> 400$"),
        (f"{tag}: http://tiffin.test before -> 400", f"-- Chrome {tag}", r"^\[http-tiffin-before\]   GET http://tiffin\.test:<port>/login -> 400$"),
        (f"{tag}: http://tiffin.test after -> 307 HSTS, then https 200", f"-- Chrome {tag}", r"^\[http-tiffin-after\]   GET http://tiffin\.test:<port>/login -> 307 · Non-Authoritative-Reason: HSTS\n\[http-tiffin-after\]   GET https://tiffin\.test:<port>/login -> 200$"),
        (f"{tag}: TransportSecurity = tiffin.test only", f"-- Chrome {tag}", r"^   the profile's TransportSecurity file \(ts40\.py\): 1 sts entry; hosts recognised: tiffin\.test \(include_subdomains True\)$"),
        (f"{tag}: NetLog TCP connects OFF loopback 0", f"-- Chrome {tag}", r"^   Chrome \(" + tag + r"\) processes left: 0 · NetLog \(netlog6\.py\): TCP connects OFF loopback 0$"),
    ]
CHECKS = {
  "build": [
    ("after/ builds offline, Downloading 0", None, r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ builds offline, Downloading 0", None, r"^build before: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("after/ = c10-tiffinbox, before/ = unit 39's after", None, r"^after/ = c10-tiffinbox byte for byte: yes · before/ = \.\./c10-unit39/after byte for byte: yes$"),
    ("the diff of record: 5 files, 0 removed", None, r"^  files: 5 · added lines \(\^\+\[\^\+\]\): \d+ · removed lines \(\^-\[\^-\]\): 0$"),
    ("application-tls.yaml is a new file", None, r"^    application-tls\.yaml: \+\d+ -0 \(new file\)$"),
    ("no main Java line, application.yaml unchanged, no migration", None, r"^  main Java files changed: 0 · application\.yaml unchanged: yes · migrations: before 9 after 9$"),
    ("the profile's keys: the bundle, server.ssl.bundle, http2", None, r"^  application-tls\.yaml keys \(not comments\): spring\.ssl\.bundle\.jks\.tiffinbox\.key\.alias spring\.ssl\.bundle\.jks\.tiffinbox\.keystore\.location spring\.ssl\.bundle\.jks\.tiffinbox\.keystore\.type server\.ssl\.bundle server\.http2\.enabled$"),
    ("no secure key in any YAML, no password in the profile", None, r" · lines naming 'secure:' in any YAML of after/: 0 · lines naming a password in application-tls\.yaml \(not comments\): 0$"),
    ("the .gitignore line tls/", None, r"^  \.gitignore lines added: tls/$"),
    ("tests: two new files, 3 @Test, no old test edited", None, r"^  TESTS: new test files DefaultRunPlainTest\.java TlsProfileTest\.java · @Test methods added 3 · test files changed that existed before 0$"),
    ("no keystore, key, certificate or password file in after/", None, r"^  files under after/ named \*\.p12 / \*\.jks / \*\.pem / \*\.key, or a password file: 0$"),
    ("web jar libs equal, only the profile file added", None, r"^web jar BOOT-INF/lib entries after (\d+) before \1 · lib names equal: yes · BOOT-INF/classes entries only in after: BOOT-INF/classes/application-tls\.yaml$"),
  ],
  "core": [
    ("T0: no profile, Tomcat (http)", "== T0:", r"^   profiles: No active profile set, falling back to 1 default profile: \"default\" · Tomcat started on port <port> \(http\) "),
    ("T0: plain http 200 HTTP/1.1", "== T0:", r"^   http://127\.0\.0\.1:<port>/login -> 200 http_version=1\.1$"),
    ("T0: https to the plain port -> curl exit 35", "== T0:", r"^   https://localhost:<port>/login \(--cacert\) -> curl exit 35 · "),
    ("T0: Asha's cookie without Secure", "== T0:", r"^   Asha signs in over plain http: POST /login -> HTTP/1\.1 302 · JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax\|$"),
    ("T0 (2d): chain line byte-equal to before/'s", "== T0B", r"^   T0's chain line, after/ vs before/ .*: byte-equal \(0 differing lines\) · bytes (\d+) / \1 · filters named 29$"),
    ("T0S: the one key marks Secure over plain http", "== T0S", r"^   Asha signs in over plain http: POST /login -> HTTP/1\.1 302 · JSESSIONID=<masked>; Path=/; Secure; HttpOnly; SameSite=Lax\|$"),
    ("T1: this start's own pid and log", "== T1:", r"^  T1: this start's pid file read \(present\) · log this start's own"),
    ("T1: no Started line, the JVM gone", "== T1:", r"^  T1: NO Started line · JVM alive: no$"),
    ("T1 (2c): 7 cause lines in the log's own order", "== T1:", r"^  T1 cause lines in the log's own order \(no sort\): 7 lines\n" + STOP[1:]),
    ("T1C: no Started line, the same 7 lines in order", "== T1C", r"^  T1C: NO Started line · JVM alive: no\n  T1C cause lines in the log's own order \(no sort\): 7 lines\n" + STOP[1:]),
    ("T2: no secure key in the tree or the start", "== T2:", r"^   the tree's application-tls\.yaml names server\.servlet\.session\.cookie\.secure: 0 lines · application\.yaml: 0 lines · start arguments naming it: 0$"),
    ("T2: Tomcat (https), profile tls", "== T2:", r"^  T2: Started line read · Tomcat started on port <port> \(https\) with context path '/' · profiles: following 1 profile is active: \"tls\"$"),
    ("T2: no trust flag -> curl exit 60 self signed", "== T2:", r"^   no --cacert, no -k -> curl exit 60 · curl: \(60\) SSL certificate problem: self signed certificate$"),
    ("T2: --cacert -> 200 over HTTP/2", "== T2:", r"^   --cacert <this run's cert> -> 200 http_version=2 · exit 0$"),
    ("T2: -k -> 200", "== T2:", r"^   -k -> 200 http_version=2$"),
    ("T2: --http1.1 -> 1.1, no flag -> 2", "== T2:", r"^-- protocol: --http1\.1 -> 200 http_version=1\.1 · \(no flag\) -> 200 http_version=2$"),
    ("T2: HSTS on https://localhost", "== T2:", r"^   https://localhost:<port>/login -> HTTP/2 200 · .*strict-transport-security: max-age=31536000 ; includeSubDomains\|"),
    ("T2: HSTS on https://127.0.0.1", "== T2:", r"^   https://127\.0\.0\.1:<port>/login -> HTTP/2 200 · .*strict-transport-security: max-age=31536000 ; includeSubDomains\|"),
    ("T2 (2b): Secure over https with no key", "== T2:", r"^-- \(2b\) Asha signs in over https, NO cookie\.secure key anywhere: POST /login -> HTTP/2 302 · JSESSIONID=<masked>; Path=/; Secure; HttpOnly; SameSite=Lax\|$"),
    ("T2: the JDK's default trust store -> PKIX", "== T2:", r"^   JDK HttpClient, the JDK's default trust store -> javax\.net\.ssl\.SSLHandshakeException: \(certificate_unknown\) PKIX path building failed"),
    ("T2: the JDK trusting this cert -> 200 HTTP_2", "== T2:", r"^   JDK HttpClient, trusting only this run's certificate -> 200 HTTP_2$"),
    ("T2: plain http to the TLS port -> 400, Tomcat's words", "== T2:", r"^-- plain http to the TLS port: 400 · body Bad Request\s+This combination of host and port requires TLS\."),
    ("FWD: the visiting order", "-- Chrome FWD", r"^   visiting order: http-localhost-before -> https-localhost -> http-localhost-after -> https-127 -> http-127-after -> http-tiffin-before -> https-tiffin -> http-tiffin-after$"),
    ("REV: the visiting order reversed", "-- Chrome REV", r"^   visiting order: http-tiffin-before -> https-tiffin -> http-tiffin-after -> https-127 -> http-127-after -> http-localhost-before -> https-localhost -> http-localhost-after$"),
  ] + chrome_rows("FWD") + chrome_rows("REV") + [
    ("untrusted: no trust flag printed", "-- Chrome untrusted", r"^   launch flag \(i\): none \(no trust flag\)$"),
    ("untrusted: ERR_CERT_AUTHORITY_INVALID", "-- Chrome untrusted", r"^\[https-localhost-untrusted\]   GET https://localhost:<port>/login -> FAILED net::ERR_CERT_AUTHORITY_INVALID$"),
    ("untrusted: TransportSecurity 'no file'", "-- Chrome untrusted", r"^   the profile's TransportSecurity file \(ts40\.py\): no file$"),
    ("untrusted: NetLog TCP connects OFF loopback 0", "-- Chrome untrusted", r"^   Chrome \(untrusted\) processes left: 0 · NetLog \(netlog6\.py\): TCP connects OFF loopback 0$"),
  ],
  "exercise": [(f"{sh} {v}", None, r"^" + sh + " " + v + r": rc " + rc + r" · " + pat) for sh in ("bash", "zsh") for v, rc, pat in (
    ("broken", "1", r"FAIL \( start: STOPPED · Error creating SSLContext in its log: yes · curl: not tried \(nothing listens\) · password value in project files: 0 · start arguments naming a password: 0 \)$"),
    ("solution", "0", r"PASS \( start: Started · Tomcat started on port <port> \(https\) · curl: GET https://localhost:<port>/login --cacert <this run's cert> -> 200 http_version=2 · password value in project files: 0 · start arguments naming a password: 0 \)$"),
    ("wrong-classic", "1", r"FAIL \( start: STOPPED · Error creating SSLContext in its log: yes · .* \) ; REFUSED BY NAME: the classic key's path secrets/server/ssl/key-store-password - the bundle reads its own key$"),
    ("wrong-yaml", "1", r"FAIL \( start: not tried \(the value grep hit\) · curl: not tried · password value in project files: 1 \(tiffinbox-web/src/main/resources/application\.yaml\) · .* \) ; REFUSED BY NAME: the password is in a YAML file$"),
    ("planted-broken", "1", r"FAIL \( start: STOPPED · "))],
  "files": [
    ("gitignore: after/ in the repository, 0 status lines", None, r"^after/ in the repository \(root \.gitignore \+ the folder's\): c10-tiffinbox/\.gitignore lines 'tls/': 1 · git status lines under tls/ or secrets/: 0$"),
    ("gitignore: after/ alone, 0 status lines", None, r"^after/ as its own repository \(only the folder's \.gitignore\): c10-tiffinbox/\.gitignore lines 'tls/': 1 · git status lines under tls/ or secrets/: 0$"),
    ("gitignore PLANT: without the line, tls/ shows", None, r"^PLANT: before/'s \.gitignore as its own repository: c10-tiffinbox/\.gitignore lines 'tls/': 0 · git status lines under tls/ or secrets/: 2 \(c10-tiffinbox/tls/cert\.pem c10-tiffinbox/tls/tiffinbox\.p12\)$"),
    ("ts40.py: 'no file'", None, r"^  a profile with no TransportSecurity file -> no file$"),
    ("ts40.py: 'reader failed'", None, r"^  a profile whose TransportSecurity file is cut short -> reader failed \(JSONDecodeError\)$"),
    ("tom40: the page is the standing read's", None, r"^page: a1a756d985225fb5143eefd9aae3183c "),
    ("tom40: 11.0.29 -> 1 range, CVE-2026-133325", None, r"^   Tomcat 11\.0\.29: 1 range\(s\) cover it: CVE-2026-133325 \(affects 11\.0\.28 to 11\.0\.29\)$"),
    ("tom40: control 11.0.27 -> 10", None, r"^   Tomcat 11\.0\.27: 10 range\(s\) cover it: "),
    ("tom40: the plant -> 2", None, r"^   Tomcat 11\.0\.29: 2 range\(s\) cover it: CVE-2099-000001 "),
    ("tom40: the jar holds 0 cluster entries", None, r"^   jar entries naming catalina/ha or tribes in the tree's web jar: 0$"),
  ],
  "scan": [
    ("every scan count reads 0 for the five files", None, None),
    ("the generated-value scan: CLEAN", None, r"^  generated-value scan \(harness/scan\.sh, the S6B probe's fixed copy\): files scanned: 5 · CLEAN "),
  ],
}

def section(t, sec):
    if sec is None: return t
    m = re.search(r"^" + re.escape(sec) + r".*$", t, re.M)
    if not m: return ""
    rest = t[m.end():]; n = re.search(r"^(== |-- Chrome )", rest, re.M)
    return t[m.start():m.end()] + (rest[: n.start()] if n else rest)

def scan_ok(t):
    rows = [l for l in t.splitlines() if l.startswith("  .r-") or l.startswith("  README.md")]
    return len(rows) == 5 and all(re.fullmatch(r"  \S+: 40\+ URL-safe run, not letters only 0 · three dot-joined base64url parts, not a dotted name 0 · a secret key=value echo 0 · Basic header value 0 · PEM block 0 · a 44-char base64 hash \(the SPKI shape\) 0", l) for l in rows)

def run(name, t):
    out = []
    for label, sec, pat in CHECKS[name]:
        ok = scan_ok(t) if pat is None else re.search(pat, section(t, sec), re.M) is not None
        out.append((label, ok))
    return out

SPECIAL = {"every scan count reads 0 for the five files": ("  README.md: 40+ URL-safe run, not letters only 0", "  README.md: 40+ URL-safe run, not letters only 1")}

def plant(name, label, t):
    if label in SPECIAL:
        a, b = SPECIAL[label]; return t.replace(a, b, 1)
    sec, pat = [(k, p) for l, k, p in CHECKS[name] if l == label][0]
    s = section(t, sec)
    if not s: return t
    def f(m):
        x = m.group(0); i = len(x) - 1
        while i > 0 and not x[i].isalnum(): i -= 1   # change the last letter or digit of the FIRST match
        return x[:i] + ("7" if x[i] != "7" else "8") + x[i + 1:]
    s2 = re.sub(pat, f, s, count=1, flags=re.M)
    i = t.find(s)
    return t[:i] + s2 + t[i + len(s):]

def main(d):
    bad = 0; n = 0; green = 0; red = 0; plants = 0
    for name in CHECKS:
        t = open(f"{d}/.r-{name}.out").read()
        for label, ok in run(name, t):
            n += 1; green += ok; print(f"{'ok ' if ok else 'RED'} {name}: {label}"); bad += not ok
        for label, _k, _p in CHECKS[name]:
            plants += 1
            if dict(run(name, plant(name, label, t)))[label]: print(f"PLANT MISSED {name}: {label}"); bad += 1
            else: red += 1
    c = open(f"{d}/.r-core.out").read()
    nb = len(re.findall(r"^-- Chrome ", c, re.M)); n0 = len(re.findall(r"NetLog \(netlog6\.py\): TCP connects OFF loopback 0$", c, re.M))
    print(f"chk40 count: Chrome blocks in .r-core.out {nb} · NetLog lines with TCP connects OFF loopback 0: {n0}")
    print(f"chk40: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
