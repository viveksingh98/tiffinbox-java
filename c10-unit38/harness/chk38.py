"""chk38.py — c10-unit38's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk38.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
A check is a pattern (re.M) that must be found inside the section it names: the "== <section head>" line up to the next "== " head (or the
whole capture when the section is None). Its plant changes the last letter or digit of the FIRST match, so the check must go red.
(Engine = c10-unit37/harness/chk37.py's, unchanged in kind; sections are this unit's "== C0:" / "== C1:" ... heads in .r-core.out.)"""
import re, sys

L = lambda s: "^" + re.escape(s) + "$"
O = "O http://127.0.0.1:21778"; E = "E http://localhost:21779"
WWW = 'WWW-Authenticate=Basic realm="Realm", charset="UTF-8"'
J401 = '{"status":401,"error":"Unauthorized","path":"/api/v1/customers/Ravi"}'
N0 = "log lines for THIS request: DefaultCorsProcessor Reject 0 · IllegalArgumentException 0 (CorsFilter frame 0, dispatcherServlet 0)"
N1 = "log lines for THIS request: DefaultCorsProcessor Reject 1 · IllegalArgumentException 0 (CorsFilter frame 0, dispatcherServlet 0)"
N500 = "log lines for THIS request: DefaultCorsProcessor Reject 0 · IllegalArgumentException 2 (CorsFilter frame 1, dispatcherServlet 1)"
VARY = "Vary=Origin Vary=Access-Control-Request-Method Vary=Access-Control-Request-Headers"
ALLOW = "Access-Control-Allow-Origin=http://127.0.0.1:21778 Access-Control-Allow-Methods=GET,POST,PATCH Access-Control-Allow-Headers=content-type, x-csrf-token Access-Control-Max-Age=1800"
PRE = lambda o, rest: "   preflight OPTIONS /api/v1/customers/Ravi (Origin " + o + ", PATCH, content-type + x-csrf-token, no credentials) -> " + rest
OPT = lambda p, rest: "   anonymous OPTIONS " + p + " (NO Origin, not a preflight, no credentials) -> " + rest
ACT = lambda o, rest: "   GET /api/v1/customers/Ravi as Asha (Basic), Origin " + o + " -> " + rest
MW = lambda v, o, rest: "   mapped write PATCH /api/v1/customers/Ravi pricePerMeal=" + v + " (Asha's session + X-CSRF-TOKEN, Origin " + o + ") -> " + rest
RAVI = lambda v: '200 · {"name":"Ravi","mealsPerDay":2,"pricePerMeal":' + v + ',"mealType":"VEG"} · ' + N0
WIT = lambda v: "    witness: stored pricePerMeal now " + v + " (GET as Asha by Basic, no Origin)"
WR = lambda n, o: "   simple-request write POST /customers name=" + n + " (Asha's session, the page's _csrf, Origin " + o + ") -> 302 · Location: http://<host>/dashboard · \n    witness: 200 · {\"name\":\"" + n + "\",\"mealsPerDay\":2,\"pricePerMeal\":1,\"mealType\":\"VEG\"}"
P401 = lambda o: L(PRE(o, "401 · " + WWW + " · body " + J401)) + r"\n" + L("    " + N0)
O401 = lambda p: "^" + re.escape(OPT(p, "401 · " + WWW + " · body ")) + r"\{"
CHECKS = {
  "build": [
    ("after/ builds offline, Downloading 0", None, r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the labelled copy builds offline, Downloading 0", None, r"^build labelled-copy: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ and after/ -> c10-unit36/after = c10-tiffinbox", None, r"^the unit's trees: before/ -> \.\./c10-unit36/after · after/ -> \.\./c10-unit36/after · after/ = c10-tiffinbox byte for byte: yes$"),
    ("the copy: 2 files, ProbeS6.java added, 1 line, 0 removed", None, r"^THE LABELLED HARNESS COPY tp vs after/: files differing 2 · files it adds: ProbeS6\.java · TiffinBoxSecurity lines added 1 removed 0 · the added line: ProbeS6\.apply\(http, env\);$"),
    ("ProbeS6: four start properties", None, r"^ProbeS6's start properties: probe\.s6\.cors probe\.s6\.cred probe\.s6\.mvccors probe\.s6\.optpermit · its first comment line: LABELLED HARNESS COPY"),
    ("the hook sits before the anchor's authorizeHttpRequests", None, r"^the hook line's place in the copy: the line after it: http\.authorizeHttpRequests\(a -> a$"),
    ("web jar libs equal", None, r"^web jar BOOT-INF/lib entries after/ (\d+) copy \1 · lib names equal: yes$"),
    ("the shipped tree declares no CORS", None, r"^the shipped tree's CORS configuration: TiffinBoxSecurity lines naming cors \(comments aside\) 0 · files in after/'s main source naming CorsConfigurationSource / addCorsMappings / CrossOrigin 0$"),
  ],
  "core": [
    ("C0: 29 filters, no CorsFilter", "C0:", L("  chain [any request]: 29 filters") + r"\n" + L("  CorsFilter in the chain line: absent (29 filters)")),
    ("C0: preflight from O 401, the entry point's header, 0 CORS lines", "C0:", P401(O)),
    ("C0: preflight from E 401", "C0:", P401(E)),
    ("C0: anonymous OPTIONS, no Origin 401", "C0:", O401("/api/v1/customers/Ravi")),
    ("C0: GET from O 200, no allow-origin header", "C0:", L(ACT(O, "200 ·  · " + N0))),
    ("C0: GET from E 200, no allow-origin header", "C0:", L(ACT(E, "200 ·  · " + N0))),
    ("C0: form write from O lands", "C0:", L(WR("Aarav", O).split("\n")[0]) + r"\n" + L(WR("Aarav", O).split("\n")[1])),
    ("C0: form write from E lands", "C0:", L(WR("Aditi", E).split("\n")[0]) + r"\n" + L(WR("Aditi", E).split("\n")[1])),
    ("C0: mapped write from E 200, stored 132", "C0:", L(MW("132", E, RAVI("132"))) + r"\n" + L(WIT("132"))),
    ("C1: 29 filters, no CorsFilter", "C1:", L("  chain [any request]: 29 filters") + r"\n" + L("  CorsFilter in the chain line: absent (29 filters)")),
    ("C1: preflight from O STILL 401 (the hook's first half)", "C1:", P401(O)),
    ("C1: GET from O 200 with allow-origin O", "C1:", L(ACT(O, "200 · " + VARY + " Access-Control-Allow-Origin=http://127.0.0.1:21778 · " + N0))),
    ("C1: GET from E 403, one Reject line", "C1:", L(ACT(E, "403 · " + VARY + " · " + N1))),
    ("C1: GET with no Origin 200", "C1:", L(ACT("none", "200 · " + VARY + " · " + N0))),
    ("C1: form write from E (unmapped path) lands", "C1:", L(WR("Bilal", E).split("\n")[0]) + r"\n" + L(WR("Bilal", E).split("\n")[1])),
    ("C1: mapped write from O 200, stored 131", "C1:", L(MW("131", O, RAVI("131"))) + r"\n" + L(WIT("131"))),
    ("C1: mapped write from E 403 Invalid CORS request, stored STAYS 131", "C1:", L(MW("132", E, "403 · <20 bytes; first line: Invalid CORS request> · " + N1)) + r"\n" + L(WIT("131"))),
    ("C1: mapped write with NO Origin 200, stored 133", "C1:", L(MW("133", "none", RAVI("133"))) + r"\n" + L(WIT("133"))),
    ("C1: DefaultCorsProcessor's Reject words", "C1:", r"^   CORS log lines, distinct .*o\.s\.web\.cors\.DefaultCorsProcessor +: Reject: 'http://localhost:21779' origin is not allowed\|"),
    ("C2: 30 filters, CorsFilter after HeaderWriterFilter before CsrfFilter", "C2:", L("  chain [any request]: 30 filters") + r"\n" + L("  CorsFilter in the chain line: position 5 of 30, after HeaderWriterFilter, before CsrfFilter")),
    ("C2: preflight from O 200 with the allow headers, Max-Age 1800 (the hook's second half)", "C2:", L(PRE(O, "200 · " + ALLOW + " · body ")) + r"\n" + L("    " + N0)),
    ("C2: preflight from E 403 Invalid CORS request, one Reject line", "C2:", L(PRE(E, "403 ·  · body Invalid CORS request")) + r"\n" + L("    " + N1)),
    ("C2: anonymous OPTIONS, no Origin STILL 401", "C2:", O401("/api/v1/customers/Ravi")),
    ("C2: form write from E (unmapped path) lands", "C2:", L(WR("Chetan", E).split("\n")[0]) + r"\n" + L(WR("Chetan", E).split("\n")[1])),
    ("C2: mapped write from E 403, stored STAYS 131", "C2:", L(MW("132", E, "403 · <20 bytes; first line: Invalid CORS request> · " + N1)) + r"\n" + L(WIT("131"))),
    ("C2: mapped write with NO Origin 200, stored 133", "C2:", L(MW("133", "none", RAVI("133"))) + r"\n" + L(WIT("133"))),
    ("C3: starts, 30 filters", "C3:", L("  C3 up on <port>") + r"\n" + L("  chain [any request]: 30 filters")),
    ("C3: preflight from O 200 with no Access-Control header", "C3:", L(PRE(O, "200 ·  · body ")) + r"\n" + L("    " + N0)),
    ("C3: GET from O 500, the IllegalArgumentException from CorsFilter's frame", "C3:", L(ACT(O, "500 ·  · " + N500))),
    ("C3: GET with no Origin 500", "C3:", L(ACT("none", "500 ·  · " + N500))),
    ("C3: mapped write with no Origin 500", "C3:", L(MW("133", "none", '500 · {"status":500,"error":"Internal Server Error","path":"/api/v1/customers/Ravi"} · ' + N500))),
    ("C3: Spring Framework's words and frame", "C3:", r"^   CORS log lines, distinct .*at org\.springframework\.web\.filter\.CorsFilter\.doFilterInternal\(CorsFilter\.java:91\).*java\.lang\.IllegalArgumentException: When allowCredentials is true, allowedOrigins cannot contain the special value \"\*\""),
    ("W: 29 filters, no CorsFilter", "W:", L("  chain [any request]: 29 filters") + r"\n" + L("  CorsFilter in the chain line: absent (29 filters)")),
    ("W: preflight from O 200 with the allow headers (MVC's)", "W:", "^" + re.escape(PRE(O, "200 · " + ALLOW + " Allow(sorted)=")) + r"[A-Z,]+ · body $"),
    ("W: preflight from E 403, one Reject line", "W:", "^" + re.escape(PRE(E, "403 · Allow(sorted)=")) + r"[A-Z,]+ · body Invalid CORS request\n" + L("    " + N1)),
    ("W: anonymous OPTIONS, no Origin, OPENED 200 (the API path)", "W:", L(OPT("/api/v1/customers/Ravi", "200 · Allow(sorted)=GET,HEAD,OPTIONS,PATCH · body "))),
    ("W: anonymous OPTIONS, no Origin, OPENED 200 (/dashboard)", "W:", L(OPT("/dashboard", "200 · Allow(sorted)=GET,HEAD,OPTIONS · body "))),
  ],
  "exercise": [],
  "scan": [
    ("every scan count reads 0 for the four files", None, None),
  ],
}
for sh in ("bash", "zsh"):
    CHECKS["exercise"] += [
      (f"broken FAILS under {sh}", None, rf"^{sh} broken: rc 1 · FAIL \( preflight from O: 401 · allow-origin O: no · allow-methods has PATCH: no · allow-headers has the x-csrf-token header: no · preflight from E: 401 · anonymous OPTIONS, no Origin: 401 \)$"),
      (f"solution PASSES under {sh}", None, rf"^{sh} solution: rc 0 · PASS \( preflight from O: 200 · allow-origin O: yes · allow-methods has PATCH: yes · allow-headers has the x-csrf-token header: yes · preflight from E: 403 · anonymous OPTIONS, no Origin: 401 \)$"),
      (f"the OPTIONS permitAll REFUSED BY NAME under {sh}", None, rf"^{sh} wrong-options: rc 1 · FAIL \( preflight from O: 200 · allow-origin O: yes · .* anonymous OPTIONS, no Origin: 200 \) ; REFUSED BY NAME: requestMatchers\(HttpMethod\.OPTIONS, \"/\*\*\"\)\.permitAll\(\) - opening every OPTIONS is not CORS in the chain \(the anonymous OPTIONS answered 200\)$"),
      (f"the planted broken route (credentials with *) FAILS under {sh}", None, rf"^{sh} plant-star: rc 1 · FAIL \( preflight from O: 200 · allow-origin O: no · allow-methods has PATCH: no · allow-headers has the x-csrf-token header: no · preflight from E: 200 · anonymous OPTIONS, no Origin: 401 \)$"),
    ]

def section(t, sec):
    if sec is None: return t
    m = re.search(r"^== " + re.escape(sec) + r" .*$", t, re.M)
    if not m: return ""
    rest = t[m.end():]; n = re.search(r"^== ", rest, re.M)
    return rest[: n.start()] if n else rest

def scan_ok(t):
    rows = [l for l in t.splitlines() if l.startswith("  .r-") or l.startswith("  README.md")]
    return len(rows) == 4 and all(re.fullmatch(r"  \S+: 40\+ URL-safe run, not letters only 0 · three dot-joined base64url parts 0 · a secret key=value echo 0 · a cookie value unmasked 0 · Basic header value 0 · Bearer value 0", l) for l in rows)

def run(name, t):
    out = []
    for label, sec, pat in CHECKS[name]:
        ok = scan_ok(t) if pat is None else re.search(pat, section(t, sec), re.M) is not None
        out.append((label, ok))
    return out

SPECIAL = {"every scan count reads 0 for the four files": ("  README.md: 40+ URL-safe run, not letters only 0", "  README.md: 40+ URL-safe run, not letters only 1")}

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
    print(f"chk38: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
