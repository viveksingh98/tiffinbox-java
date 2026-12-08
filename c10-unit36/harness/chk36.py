"""chk36.py — c10-unit36's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk36.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
A check is a pattern (re.M) that must be found inside the section it names: the "== <section head>" line up to the next "== " head (or the
whole capture when the section is None). Its plant changes the last letter or digit of the FIRST match, so the check must go red.
(Engine = c10-unit35/harness/chk35.py's plant(): unchanged in kind; sections are this unit's "== core u36" / "== chrome cN" heads.)"""
import re, sys

def j(s): return re.escape(s)
W404 = lambda n: r"   witness: GET /api/v1/customers/" + n + r" as Asha -> 404 · "
W200 = lambda n: r"   witness: GET /api/v1/customers/" + n + r" as Asha -> 200 · \{\"name\":\"" + n + r"\""
CW404 = lambda n: r"^  witness: GET /api/v1/customers/" + n + r" as Asha -> 404 · 404 \(no such customer\)$"
CW200 = lambda n: r"^  witness: GET /api/v1/customers/" + n + r" as Asha -> 200 · \{\"name\":\"" + n + r"\""
TCP0 = r"^  NetLog \(netlog6\.py, by event type\): TCP connects OFF loopback 0"
CHECKS = {
  "build": [
    ("after/ builds offline, Downloading 0", None, r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ builds offline, Downloading 0", None, r"^build before: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the attack copy builds offline, Downloading 0", None, r"^build attack-copy: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("after/ = c10-tiffinbox byte for byte", None, r"^after/ = c10-tiffinbox byte for byte: yes$"),
    ("the diff of record: 4 files", None, r"^  files: 4 · added lines"),
    ("the key: one key, two YAML lines, under server.servlet.session", None, r"^  THE KEY \(application\.yaml\): non-comment lines added 2 · they read: cookie: same-site: lax · under server\.servlet\.session: yes$"),
    ("the Javadoc: the false line gone, _csrf named, 0 code lines", None, r"^  THE JAVADOC \(DashboardPage\): the old line \"The form carries no CSRF token\" before 1 after 0 · after names _csrf: [1-9][0-9]* · code lines changed \(not Javadoc/comment\) 0$"),
    ("tests: one new file, 2 @Test, no old test edited", None, r"^  TESTS: new test files CsrfSameSiteTest\.java · @Test methods added 2 · test files changed that existed before 0$"),
    ("the chain untouched, no migration", None, r"^  TiffinBoxSecurity unchanged: yes · migrations: before 9 after 9$"),
    ("the attack copy: 2 files, 1 line, 1 switch", None, r"^THE ATTACK COPY tp vs before/: files differing 2 · TiffinBoxSecurity lines added 1 removed 0 · the added line: ProbeS6\.apply\(http, env\); · ProbeS6's switches \(case / if on a probe property\): 1 · "),
    ("attack/README.md's first line", None, r"^attack/README\.md first line: CSRF OFF — an attack copy, never run as TiffinBox$"),
    ("web jar libs equal before / after", None, r"^web jar BOOT-INF/lib entries before/ (\d+) after/ \1 · lib names equal: yes$"),
  ],
  "core": [
    ("A: 29 filters on the new anchor", "core u36", r"^  A up on 21750\n  chain \[any request\]: 29 filters$"),
    ("A: the sign-in's Set-Cookie ends SameSite=Lax", "core u36", r"^  its Set-Cookie, value masked: JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax\|$"),
    ("A: the page's hidden _csrf, 96 chars", "core u36", r"^  GET /customers/new \(Thymeleaf's form\): hidden _csrf present, 96 chars"),
    ("A: two loads, two values", "core u36", r"^  two loads of the page: the two _csrf values equal: false$"),
    ("A: no CSRF cookie", "core u36", r"^  a CSRF cookie in Asha's jar: 0 · cookie names: JSESSIONID $"),
    ("A1: the forged-shape post 403, 275 bytes text/html", "core u36", r"^  POST /customers name=Mallory \(Origin http://127\.0\.0\.1:21756, Asha's cookie, _csrf NONE\) -> 403 · text/html;charset=UTF-8 · body 275 bytes$"),
    ("A1: 1 CsrfFilter line for that request", "core u36", r"^  POST /customers name=Mallory .* -> 403 .*\n   CsrfFilter 'Invalid CSRF token' lines written by THIS request: 1$"),
    ("A1: Mallory 404", "core u36", r"-> 403 .*\n.*\n" + W404("Mallory")),
    ("A1: CsrfFilter's words", "core u36", r"^   Spring Security's line \(the last CsrfFilter line, host masked\): CsrfFilter +: Invalid CSRF token found for <host>/customers$"),
    ("A1: the JSON client's 403 body, 1 line", "core u36", r"^   the 403 for a JSON client: POST /customers as jar -> 403 · \{\"status\":403,\"error\":\"Forbidden\",\"path\":\"/customers\"\} · CsrfFilter lines for it: 1$"),
    ("A2: with the page's _csrf 302 /dashboard, Malini 200", "core u36", r"name=Malini .* -> 302 · Location http://<host>/dashboard .*\n   CsrfFilter 'Invalid CSRF token' lines written by THIS request: 0\n" + W200("Malini")),
    ("A3: the first page's value still good, Manoj 200", "core u36", r"name=Manoj .* -> 302 · Location http://<host>/dashboard .*\n.*\n" + W200("Manoj")),
    ("B: the attack copy 28 filters", "core u36", r"^  B up on 21751\n  chain \[any request\]: 28 filters$"),
    ("B1: the same shape 302, 0 lines, Mallory 200", "core u36", r"^-- B1 .*\n.* -> 302 · Location http://<host>/dashboard .*\n   CsrfFilter 'Invalid CSRF token' lines written by THIS request: 0\n" + W200("Mallory")),
    ("C: the copy without its switch 29 filters", "core u36c", r"^  chain \[any request\]: 29 filters$"),
    ("C1: the copy without its switch 403, 1 line, Mallory 404", "core u36c", r"-> 403 · text/html;charset=UTF-8 · body 275 bytes\n   CsrfFilter 'Invalid CSRF token' lines written by THIS request: 1\n" + W404("Mallory")),
    ("X: under the key remember-me carries no SameSite", "core u36x", r"^== tree: anchor \(ta\)\n.*\n   POST /login \(remember-me ticked\) -> 302 · Set-Cookie: JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax\|remember-me=<masked>; Expires=<date>; Max-Age=1209600; Path=/; HttpOnly\|$"),
    ("X: before/ JSESSIONID without SameSite", "core u36x", r"^== tree: before \(tbe\)\n   GET /login \(anonymous\) Set-Cookie: JSESSIONID=<masked>; Path=/; HttpOnly\|$"),
    ("E1: unit 35's hook row 403, TiffinBox's words", "core u36e", r"^PATCH /api/v1/customers/Ravi as jar -> 403 · \{\"detail\":\"only the owner sets a price\",\"status\":403,\"title\":\"Forbidden\"\}$"),
    ("E1: the stored price 120", "core u36e", r"^   witness: Ravi's row read by Asha: \{\"name\":\"Ravi\",\"mealsPerDay\":2,\"pricePerMeal\":120,\"mealType\":\"VEG\"\}$"),
    ("E2: unit 32's rename 200, Ravindra 200, Ravi 404", "core u36e", r"^-- E2 .*\nPATCH /api/v1/customers/Ravi as jar -> 200 .*\n   witness: Asha GET /api/v1/customers/Ravindra -> 200 · /Ravi -> 404$"),
  ],
  "chrome": [
    ("anchor: Chrome stores SameSite Lax", "chrome c1", r"^\[sign-in\] JSESSIONID in Chrome's store: HttpOnly true · Secure false · SameSite Lax "),
    ("anchor cross (fresh): 403, cookie BLOCKED SchemefulSameSiteLax", "chrome c1", r"^\[cross\]   POST TB/customers -> 403 · JSESSIONID BLOCKED SchemefulSameSiteLax$"),
    ("anchor cross: 1 CsrfFilter line", "chrome c1", r"^\[cross\]   CsrfFilter 'Invalid CSRF token' lines written during this step: 1$"),
    ("anchor same: 403, ATTACHED", "chrome c1", r"^\[same\]   POST TB/customers -> 403 · JSESSIONID ATTACHED$"),
    ("anchor same: 1 CsrfFilter line", "chrome c1", r"^\[same\]   CsrfFilter 'Invalid CSRF token' lines written during this step: 1$"),
    ("anchor aged: 403, BLOCKED SchemefulSameSiteLax", "chrome c1", r"^\[aged\]   POST TB/customers -> 403 · JSESSIONID BLOCKED SchemefulSameSiteLax$"),
    ("anchor: TCP off loopback 0", "chrome c1", TCP0),
    ("anchor: Xavier 404", "chrome c1", CW404("Xavier")),
    ("anchor: Yusuf 404", "chrome c1", CW404("Yusuf")),
    ("anchor: Zoya 404", "chrome c1", CW404("Zoya")),
    ("attack: /login 500, the copy's own form", "chrome c2", r"^\[sign-in\] GET /login: GET TB/login 500 .*Spring Security's sign-in form on the page: false$"),
    ("attack: no SameSite in Chrome's store", "chrome c2", r"^\[sign-in\] JSESSIONID in Chrome's store: HttpOnly true · Secure false · SameSite \(none set\) "),
    ("attack cross (fresh): 302 ATTACHED", "chrome c2", r"^\[cross\]   POST TB/customers -> 302 · JSESSIONID ATTACHED$"),
    ("attack same: 302 ATTACHED", "chrome c2", r"^\[same\]   POST TB/customers -> 302 · JSESSIONID ATTACHED$"),
    ("attack aged: BLOCKED UnspecifiedTreatedAsLax", "chrome c2", r"^\[aged\]   POST TB/customers -> 302 · JSESSIONID BLOCKED SchemefulSameSiteUnspecifiedTreatedAsLax$"),
    ("attack: TCP off loopback 0", "chrome c2", TCP0),
    ("attack: Xavier 200", "chrome c2", CW200("Xavier")),
    ("attack: Yusuf 200", "chrome c2", CW200("Yusuf")),
    ("attack: Zoya 404", "chrome c2", CW404("Zoya")),
    ("attack: 0 CsrfFilter lines", "chrome c2", r"^  CsrfFilter lines in the JVM log: 0$"),
    ("noswitch cross (fresh): 403 ATTACHED", "chrome c3", r"^\[cross\]   POST TB/customers -> 403 · JSESSIONID ATTACHED$"),
    ("noswitch same: 403 ATTACHED", "chrome c3", r"^\[same\]   POST TB/customers -> 403 · JSESSIONID ATTACHED$"),
    ("noswitch aged: 403 BLOCKED UnspecifiedTreatedAsLax", "chrome c3", r"^\[aged\]   POST TB/customers -> 403 · JSESSIONID BLOCKED SchemefulSameSiteUnspecifiedTreatedAsLax$"),
    ("noswitch: 3 CsrfFilter lines", "chrome c3", r"^  CsrfFilter lines in the JVM log: 3$"),
    ("noswitch: TCP off loopback 0", "chrome c3", TCP0),
    ("noswitch: Xavier 404", "chrome c3", CW404("Xavier")),
    ("noswitch: Yusuf 404", "chrome c3", CW404("Yusuf")),
    ("lax-same-first: the order printed", "chrome c4", r"^  tree tp · args: --probe\.s6\.csrf=off --server\.servlet\.session\.cookie\.same-site=lax · the step ORDER: same cross $"),
    ("lax-same-first: same 302 ATTACHED", "chrome c4", r"^\[same\]   POST TB/customers -> 302 · JSESSIONID ATTACHED$"),
    ("lax-same-first: cross 302 BLOCKED SchemefulSameSiteLax", "chrome c4", r"^\[cross\]   POST TB/customers -> 302 · JSESSIONID BLOCKED SchemefulSameSiteLax$"),
    ("lax-same-first: Yusuf 200", "chrome c4", CW200("Yusuf")),
    ("lax-same-first: Xavier 404", "chrome c4", CW404("Xavier")),
    ("lax-same-first: TCP off loopback 0", "chrome c4", TCP0),
    ("cross-then-get: the post 403 BLOCKED", "chrome c5", r"^\[cross\]   POST TB/customers -> 403 · JSESSIONID BLOCKED SchemefulSameSiteLax$"),
    ("cross-then-get: GET /dashboard 302 -> /login 200", "chrome c5", r"^\[after\] an authenticated GET /dashboard in the same tab: GET TB/dashboard 302 · JSESSIONID ATTACHED -> GET TB/login 200 "),
    ("cross-then-get: Xavier 404", "chrome c5", CW404("Xavier")),
    ("cross-then-get: TCP off loopback 0", "chrome c5", TCP0),
  ],
  "exercise": [
    ("broken FAILS under bash", None, r"^bash broken: rc 1 · FAIL \( the step ORDER: same cross · same-site page: POST 302 JSESSIONID ATTACHED -> Yusuf 200 · cross-site page: POST 302 JSESSIONID ATTACHED -> Xavier 200 \)$"),
    ("broken FAILS under zsh -f", None, r"^zsh broken: rc 1 · FAIL \( the step ORDER: same cross · same-site page: POST 302 JSESSIONID ATTACHED -> Yusuf 200 · cross-site page: POST 302 JSESSIONID ATTACHED -> Xavier 200 \)$"),
    ("solution PASSES under bash", None, r"^bash solution: rc 0 · PASS \( the step ORDER: same cross · same-site page: POST 403 JSESSIONID ATTACHED -> Yusuf 404 · cross-site page: POST 403 JSESSIONID ATTACHED -> Xavier 404 \)$"),
    ("solution PASSES under zsh -f", None, r"^zsh solution: rc 0 · PASS \( the step ORDER: same cross · same-site page: POST 403 JSESSIONID ATTACHED -> Yusuf 404 · cross-site page: POST 403 JSESSIONID ATTACHED -> Xavier 404 \)$"),
    ("SameSite alone REFUSED BY NAME under bash", None, r"^bash refused: rc 1 · FAIL \( .*Yusuf 200 .*Xavier 404 \) ; REFUSED BY NAME: SameSite alone - SameSite is not CSRF protection: the same-site page still posts \(Yusuf 200\)$"),
    ("SameSite alone REFUSED BY NAME under zsh -f", None, r"^zsh refused: rc 1 · FAIL \( .*Yusuf 200 .*Xavier 404 \) ; REFUSED BY NAME: SameSite alone - SameSite is not CSRF protection: the same-site page still posts \(Yusuf 200\)$"),
  ],
  "scan": [
    ("every scan count reads 0 for the five files", None, None),
  ],
}

def section(t, sec):
    if sec is None: return t
    m = re.search(r"^== " + re.escape(sec) + r"\b.*$", t, re.M)
    if not m: return ""
    rest = t[m.end():]; n = re.search(r"^== ", rest, re.M)
    if sec.startswith("core") or sec.startswith("chrome"):
        n = re.search(r"^== (core|chrome) ", rest, re.M)
    return rest[: n.start()] if n else rest

def scan_ok(t):
    rows = [l for l in t.splitlines() if l.startswith("  .r-") or l.startswith("  README.md")]
    return len(rows) == 5 and all(re.fullmatch(r"  \S+: 40\+ URL-safe run, not letters only 0 · three dot-joined base64url parts 0 · a secret key=value echo 0 · Basic header value 0 · Bearer value 0", l) for l in rows)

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
    print(f"chk36: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
