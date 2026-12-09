"""chk39.py — c10-unit39's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk39.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
A check is a pattern (re.M) that must be found inside the section it names: the "== <section head>" line up to the next "== chrome " head (or
the whole capture when the section is None). Its plant changes the last letter or digit of the FIRST match, so the check must go red.
(Engine = c10-unit36/harness/chk36.py's: unchanged in kind; sections are this unit's "== chrome <ROW>:" heads.) Also prints two counts the
README cites (NetLog lines and those with TCP connects OFF loopback 0; ASSERT lines and those that PASS) - counts, not checks."""
import re, sys

SS = r"^\[same-site-framer\]   "
TCP0 = r"TCP connects OFF loopback 0 "
CHECKS = {
  "build": [
    ("tp builds offline, Downloading 0", None, r"^build harness-copy-before: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("tpx builds offline, Downloading 0", None, r"^build harness-copy-after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("after/ = c10-tiffinbox, before/ = unit 36's after", None, r"^after/ = c10-tiffinbox byte for byte: yes · before/ = \.\./c10-unit36/after byte for byte: yes$"),
    ("the diff of record: 3 files, 0 removed", None, r"^  files: 3 · added lines \(\^\+\[\^\+\]\): \d+ · removed lines \(\^-\[\^-\]\): 0$"),
    ("the chain: 3 code lines, the two calls", None, r"^  THE CHAIN \(TiffinBoxSecurity\): code lines added \(not comment / Javadoc\) 3 · removed 0 · they read: \.headers\(h -> h \.contentSecurityPolicy\(c -> c\.policyDirectives\(\"frame-ancestors 'none'\"\)\) \.referrerPolicy\(r -> r\.policy\(ReferrerPolicy\.SAME_ORIGIN\)\)\)$"),
    ("one headers(...) call, before none", None, r"^  headers\(\.\.\.\) calls in the chain: before 0 after 1 · "),
    ("tests: one new file, 2 @Test, no old test edited", None, r"^  TESTS: new test files SecurityHeadersTest\.java · @Test methods added 2 · test files changed that existed before 0$"),
    ("no migration, application.yaml unchanged", None, r"^  migrations: before 9 after 9 · application\.yaml unchanged: yes$"),
    ("tp: 2 files, 1 hook line", None, r"^THE HARNESS COPY tp vs its tree \(tbe\): files differing 2 · TiffinBoxSecurity lines added 1 removed 0 · the added line: ProbeS6B\.apply\(http, env\);$"),
    ("tpx: 2 files, 1 hook line", None, r"^THE HARNESS COPY tpx vs its tree \(ta\): files differing 2 · TiffinBoxSecurity lines added 1 removed 0 · the added line: ProbeS6B\.apply\(http, env\);$"),
    ("ProbeS6B's five switch properties", None, r"^  ProbeS6B's switches \(a probe property read\): probe\.s6\.csp probe\.s6\.frame probe\.s6\.nosniff probe\.s6\.permissions probe\.s6\.referrer · "),
    ("harness/README.md's first line", None, r"^harness/README\.md first line: HARNESS — a page TiffinBox never serves$"),
    ("web jar libs equal tp / tpx (no new dependency)", None, r"^web jar BOOT-INF/lib entries tp (\d+) tpx \1 · lib names equal: yes$"),
  ],
  "core": [
    ("both trees up", None, r"^  HB up on 21780\n  HX up on 21783$"),
  ] + [(f"{n}: exactly the two new lines, statuses equal", None,
        r"^-- " + re.escape(n) + r": .*\n   before \(tp\): (HTTP/1\.1 \d+ +· body \d+ bytes) · header lines (\d+)\n   after \(tpx\): \1 · header lines \d+\n(     after: .*\n)+   lines only before: 0 · only after: 2 · they read: > Content-Security-Policy: frame-ancestors 'none'\|> Referrer-Policy: same-origin\| · status lines equal: yes$")
       for n in ("login", "dashboard", "api-ravi", "api-ravi-inm", "css", "css-ims")] + [
    ("C10-17: ETag under no-store on the API", None, r"^-- api-ravi: .*\n.*HTTP/1\.1 200 .*\n.*\n(     after: .*\n)*     after: ETag: \"v0\"$"),
    ("C10-17: If-None-Match -> 304", None, r"^-- api-ravi-inm: .*\n   before \(tp\): HTTP/1\.1 304 .*\n   after \(tpx\): HTTP/1\.1 304 "),
    ("the stylesheet keeps max-age=31536000", None, r"^-- css: .*\n(.*\n){2}(     after: .*\n)*     after: Cache-Control: max-age=31536000$"),
    ("the stylesheet's If-Modified-Since -> 304", None, r"^-- css-ims: .*\n   before \(tp\): HTTP/1\.1 304 .*\n   after \(tpx\): HTTP/1\.1 304 "),
  ],
  "chrome": [
    ("A: XFO DENY, no CSP, no Referrer-Policy on /dashboard", "A", r"^   GET /dashboard \(Asha, Basic\): HTTP/1\.1 200  · X-Content-Type-Options: nosniff\|X-Frame-Options: DENY\|Content-Type: text/html;charset=UTF-8\|$"),
    ("A: Chrome's XFO deny words for the same-site framer", "A", SS + r"Chrome: log error \[other\] Refused to display 'http://localhost:<port>/' in a frame because it set 'X-Frame-Options' to 'deny'\.$"),
    ("A: the cross-site frame: /dashboard 302", "A", r"^\[cross-site-framer\]   GET http://localhost:<port>/dashboard -> 302$"),
    ("A: text/plain script refused (nosniff)", "A", r"^\[harness-page\]   Chrome: log error \[security\] Refused to execute script from 'http://localhost:<port>/probe39/typed' because its MIME type \('text/plain'\) is not executable"),
    ("A: Referer = the origin", "A", r"Referer sent: http://localhost:<port>/ · status 200$"),
    ("A: every ASSERT PASS", "A", r"^  ASSERT A xfo=yes: got yes -> PASS\n  ASSERT A csp=no: got no -> PASS\n  ASSERT A inside=no: got no -> PASS\n  ASSERT A passkey=1: got 1 -> PASS\n  ASSERT A referer=origin: got origin -> PASS$"),
    ("B: no XFO line on /dashboard", "B", r"^   GET /dashboard X-Frame-Options lines: 0$"),
    ("B: the same-site frame: /dashboard 200", "B", SS + r"GET http://localhost:<port>/dashboard -> 200$"),
    ("B: the dashboard read inside the frame", "B", SS + r"child frame url http://localhost:<port>/dashboard · read inside it: Dashboard · TiffinBox \| http://localhost:<port>/dashboard$"),
    ("B: every ASSERT PASS", "B", r"^  ASSERT B xfo=no: got no -> PASS\n  ASSERT B csp=no: got no -> PASS\n  ASSERT B inside=yes: got yes -> PASS\n  ASSERT B passkey=1: got 1 -> PASS\n  ASSERT B referer=origin: got origin -> PASS$"),
    ("F: CSP words for the same-site framer", "F", SS + r"Chrome: log error \[security\] Framing 'http://localhost:<port>/' violates the following Content Security Policy directive: \"frame-ancestors 'none'\"\. The request has been blocked\.$"),
    ("F: every ASSERT PASS", "F", r"^  ASSERT F xfo=no: got no -> PASS\n  ASSERT F csp=yes: got yes -> PASS\n  ASSERT F inside=no: got no -> PASS\n  ASSERT F passkey=1: got 1 -> PASS\n  ASSERT F referer=origin: got origin -> PASS$"),
    ("X: the three header lines on /dashboard", "X", r"^   GET /dashboard \(Asha, Basic\): HTTP/1\.1 200  · X-Content-Type-Options: nosniff\|X-Frame-Options: DENY\|Content-Security-Policy: frame-ancestors 'none'\|Referrer-Policy: same-origin\|Content-Type: text/html;charset=UTF-8\|$"),
    ("X: CSP words for the same-site framer", "X", SS + r"Chrome: log error \[security\] Framing 'http://localhost:<port>/' violates the following Content Security Policy directive: \"frame-ancestors 'none'\"\. The request has been blocked\.$"),
    ("X: kURLViolation for the same-site framer", "X", SS + r"Chrome: issue ContentSecurityPolicyIssue kURLViolation directive=frame-ancestors$"),
    ("X: two fetches, no If-None-Match, 200, no-store", "X", r"^\[c10-17\] fetch #1 GET /api/v1/customers/Ravi -> page saw 200 · request sent If-None-Match: no · network status 200 · ETag \"v0\" · Cache-Control no-cache, no-store, max-age=0, must-revalidate · served from network\n\[c10-17\] fetch #2 GET /api/v1/customers/Ravi -> page saw 200 · request sent If-None-Match: no · "),
    ("X: every ASSERT PASS", "X", r"^  ASSERT X csp=yes: got yes -> PASS\n  ASSERT X xfo=no: got no -> PASS\n  ASSERT X inside=no: got no -> PASS\n  ASSERT X passkey=1: got 1 -> PASS\n  ASSERT X referer=none: got none -> PASS$"),
    ("SO: X-Frame-Options SAMEORIGIN on /dashboard", "SO", r"^   GET /dashboard \(Asha, Basic\): HTTP/1\.1 200  · X-Content-Type-Options: nosniff\|X-Frame-Options: SAMEORIGIN\|Content-Type: text/html;charset=UTF-8\|$"),
    ("SO: Chrome's sameorigin words", "SO", SS + r"Chrome: log error \[other\] Refused to display 'http://localhost:<port>/' in a frame because it set 'X-Frame-Options' to 'sameorigin'\.$"),
    ("SO: every ASSERT PASS", "SO", r"^  ASSERT SO so=yes: got yes -> PASS\n  ASSERT SO xfo=no: got no -> PASS\n  ASSERT SO csp=no: got no -> PASS\n  ASSERT SO inside=no: got no -> PASS$"),
    ("PP: the Permissions-Policy line on /dashboard", "PP", r"^   GET /dashboard \(Asha, Basic\): HTTP/1\.1 200  · X-Content-Type-Options: nosniff\|X-Frame-Options: DENY\|Permissions-Policy: camera=\(\), microphone=\(\), geolocation=\(\)\|"),
    ("PP: every ASSERT PASS", "PP", r"^  ASSERT PP xfo=yes: got yes -> PASS\n  ASSERT PP inside=no: got no -> PASS$"),
  ] + [(f"{r}: NetLog TCP connects OFF loopback 0, both Chromes", r, r"^  Chrome \(one\) processes left from this profile: 0 · NetLog \(netlog6\.py\): " + TCP0 + r"(.*\n)+  Chrome \(two\) processes left from this profile: 0 · NetLog \(netlog6\.py\): " + TCP0)
       for r in ("A", "B", "F", "X", "SO", "PP")],
  "exercise": [
    ("broken FAILS under bash", None, r"^bash broken: rc 1 · FAIL \( framer page served: 1 · Chrome kURLViolation directive=frame-ancestors: no · dashboard read inside the frame: yes · X-Frame-Options lines on /dashboard: 0 \)$"),
    ("solution PASSES under bash", None, r"^bash solution: rc 0 · PASS \( framer page served: 1 · Chrome kURLViolation directive=frame-ancestors: yes · dashboard read inside the frame: no · X-Frame-Options lines on /dashboard: 0 \)$"),
    ("default-src REFUSED BY NAME under bash", None, r"^bash refused-default-src: rc 1 · FAIL \(.*dashboard read inside the frame: yes.*\) ; REFUSED BY NAME: default-src 'self' alone - with default-src 'self' alone, Chrome still framed her dashboard$"),
    ("sameOrigin REFUSED BY NAME under bash", None, r"^bash refused-sameorigin: rc 1 · FAIL \(.*X-Frame-Options lines on /dashboard: 1 \(SAMEORIGIN\) \) ; REFUSED BY NAME: frameOptions sameOrigin - X-Frame-Options is back on: the task forbids it \(X-Frame-Options: SAMEORIGIN\)$"),
    ("broken FAILS under zsh -f", None, r"^zsh broken: rc 1 · FAIL \( framer page served: 1 · Chrome kURLViolation directive=frame-ancestors: no · dashboard read inside the frame: yes · X-Frame-Options lines on /dashboard: 0 \)$"),
    ("solution PASSES under zsh -f", None, r"^zsh solution: rc 0 · PASS \( framer page served: 1 · Chrome kURLViolation directive=frame-ancestors: yes · dashboard read inside the frame: no · X-Frame-Options lines on /dashboard: 0 \)$"),
    ("default-src REFUSED BY NAME under zsh -f", None, r"^zsh refused-default-src: rc 1 · FAIL \(.*\) ; REFUSED BY NAME: default-src 'self' alone - with default-src 'self' alone, Chrome still framed her dashboard$"),
    ("sameOrigin REFUSED BY NAME under zsh -f", None, r"^zsh refused-sameorigin: rc 1 · FAIL \(.*\) ; REFUSED BY NAME: frameOptions sameOrigin - X-Frame-Options is back on: the task forbids it \(X-Frame-Options: SAMEORIGIN\)$"),
  ],
  "scan": [
    ("every scan count reads 0 for the five files", None, None),
    ("the generated-value scan CLEAN", None, r"^  generated-value scan \(harness/scan\.sh, the S6B probe's fixed copy\): files scanned: 5 · CLEAN \(0 generated values, 0 scratch paths, 0 JWTs, 0 auth headers\) $"),
  ],
}

def section(t, sec):
    if sec is None: return t
    m = re.search(r"^== chrome " + re.escape(sec) + r":.*$", t, re.M)
    if not m: return ""
    rest = t[m.end():]; n = re.search(r"^== chrome ", rest, re.M)
    return rest[: n.start()] if n else rest

def scan_ok(t):
    rows = [l for l in t.splitlines() if l.startswith("  .r-") or l.startswith("  README.md")]
    return len(rows) == 5 and all(re.fullmatch(r"  \S+: 40\+ URL-safe run, not letters only 0 · three dot-joined base64url parts 0 · a secret key=value echo 0 · Basic header value 0 · Bearer value 0 · sha256 hash longer than 12 0", l) for l in rows)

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
    c = open(f"{d}/.r-chrome.out").read()
    nl = len(re.findall(r"NetLog \(netlog6", c)); n0 = len(re.findall(r"NetLog \(netlog6\.py\): TCP connects OFF loopback 0 ", c))
    na = len(re.findall(r"^  ASSERT ", c, re.M)); npass = len(re.findall(r"^  ASSERT .* -> PASS$", c, re.M))
    print(f"chk39 count: NetLog lines in .r-chrome.out {nl} · with TCP connects OFF loopback 0: {n0} · ASSERT lines {na} · PASS {npass}")
    print(f"chk39: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
