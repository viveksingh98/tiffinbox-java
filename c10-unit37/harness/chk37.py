"""chk37.py — c10-unit37's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk37.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
A check is a pattern (re.M) that must be found inside the section it names: the "== <section head>" line up to the next "== " head (or the
whole capture when the section is None). Its plant changes the last letter or digit of the FIRST match, so the check must go red.
(Engine = c10-unit36/harness/chk36.py's plant(): unchanged in kind; sections are this unit's "== S:" / "== K:" ... heads in .r-core.out.)"""
import re, sys

PR = lambda v, hdr, st, n, stored, ck=r"": (r"^   PATCH Ravi pricePerMeal=" + v + r" · CSRF header: " + hdr + r" -> " + st + r"(?: · \{[^}]*\})? · CsrfFilter lines for THIS request: "
                                    + n + r" · Set-Cookie on the answer: " + ck + r" · stored now " + stored + r"$")
J403 = r"\{\"status\":403,\"error\":\"Forbidden\",\"path\":\"/api/v1/customers/Ravi\"\}"
CLEAR = r"XSRF-TOKEN=\(empty\); Expires=Thu, 01 Jan 1970 00:00:10 GMT; Path=/\|"
CHECKS = {
  "build": [
    ("after/ builds offline, Downloading 0", None, r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the labelled copy builds offline, Downloading 0", None, r"^build labelled-copy: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ and after/ -> c10-unit36/after = c10-tiffinbox", None, r"^the unit's trees: before/ -> \.\./c10-unit36/after · after/ -> \.\./c10-unit36/after · after/ = c10-tiffinbox byte for byte: yes$"),
    ("the copy: 2 files, ProbeS6.java added, 1 line, 0 removed", None, r"^THE LABELLED HARNESS COPY tp vs after/: files differing 2 · files it adds: ProbeS6\.java · TiffinBoxSecurity lines added 1 removed 0 · the added line: ProbeS6\.apply\(http, env\);$"),
    ("ProbeS6: four switch values, one property", None, r"^ProbeS6's switch values \(case lines\): off spa cookie cookieplain · start properties it reads: probe\.s6\.csrf · its first comment line: LABELLED HARNESS COPY"),
    ("web jar libs equal", None, r"^web jar BOOT-INF/lib entries after/ (\d+) copy \1 · lib names equal: yes$"),
    ("the shipped tree: no CookieCsrfTokenRepository", None, r"a CookieCsrfTokenRepository anywhere in after/'s main source: 0 · the session cookie key in application\.yaml: same-site: lax$"),
  ],
  "core": [
    ("S: 29 filters", "S:", r"^  chain \[any request\]: 29 filters$"),
    ("S: no XSRF-TOKEN on GET /login; the session cookie SameSite=Lax", "S:", r"^  GET /login \(anonymous\) -> 200 · Set-Cookie: JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax\|$"),
    ("S: jar 0 after sign-in", "S:", r"^  XSRF-TOKEN in the jar now: 0$"),
    ("S: X-CSRF-TOKEN page value (96, masked) 200, stored 101", "S:", PR("101", r"the page's value \(X-CSRF-TOKEN\), 96 chars = masked by its length", "200", "0", "101")),
    ("S: X-XSRF-TOKEN 403, 1 line", "S:", PR("102", r"the page's value \(X-XSRF-TOKEN\), 96 chars = masked by its length", "403 · " + J403, "1", "101")),
    ("S: none 403, 1 line", "S:", PR("103", "none", "403 · " + J403, "1", "101")),
    ("K: 29 filters", "K:", r"^  chain \[any request\]: 29 filters$"),
    ("K: GET /login sets XSRF-TOKEN, no HttpOnly", "K:", r"^  GET /login \(anonymous\) -> 200 · Set-Cookie: XSRF-TOKEN=<masked>; Path=/\|"),
    ("K: XSRF-TOKEN carries no SameSite", "K:", r"^  XSRF-TOKEN's Set-Cookie on GET /login carries SameSite: no · HttpOnly: no · an XSRF-TOKEN Set-Cookie on it: 1$"),
    ("K: the sign-in CLEARS it (Expires value)", "K:", r"^  POST /login -> 302 · Location: http://<host>/ · Set-Cookie: " + CLEAR + r"JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax\|$"),
    ("K: jar 0", "K:", r"^  XSRF-TOKEN in the jar now: 0$"),
    ("K: first write 403, 1 line, stored 120, the 403 answer sets XSRF-TOKEN", "K:", PR("111", r"NO cookie value \(X-XSRF-TOKEN empty\) \(the first write after sign-in\)", "403 · " + J403, "1", "120", r"XSRF-TOKEN=<masked>; Path=/\|")),
    ("K: CsrfFilter's words", "K:", r"^   CsrfFilter's last line \(host masked\): CsrfFilter +: Invalid CSRF token found for <host>/api/v1/customers/Ravi$"),
    ("K: page value 96 masked 200", "K:", PR("112", r"the page's value \(X-XSRF-TOKEN\), 96 chars = masked by its length", "200", "0", "112")),
    ("K: raw cookie 36 403", "K:", PR("113", r"the cookie's value \(X-XSRF-TOKEN\), 36 chars \(after the page load\)", "403 · " + J403, "1", "112")),
    ("K: X-CSRF-TOKEN 403", "K:", PR("114", r"the page's value \(X-CSRF-TOKEN\), 96 chars = masked by its length", "403 · " + J403, "1", "112")),
    ("KP: first write 403 (the wrong solution), 1 line", "KP:", PR("111", r"NO cookie value \(X-XSRF-TOKEN empty\) \(the first write after sign-in\)", "403 · " + J403, "1", "120", r"XSRF-TOKEN=<masked>; Path=/\|")),
    ("KP: the page value is 36 = raw by its length, 200", "KP:", PR("112", r"the page's value \(X-XSRF-TOKEN\), 36 chars = raw by its length", "200", "0", "112")),
    ("KP: raw cookie 36 200", "KP:", PR("113", r"the cookie's value \(X-XSRF-TOKEN\), 36 chars \(after the page load\)", "200", "0", "113")),
    ("SPA: the sign-in clears AND re-sets", "SPA:", r"^  POST /login -> 302 · Location: http://<host>/ · Set-Cookie: " + CLEAR + r"XSRF-TOKEN=<masked>; Path=/\|JSESSIONID=<masked>; Path=/; HttpOnly; SameSite=Lax\|$"),
    ("SPA: jar 1", "SPA:", r"^  XSRF-TOKEN in the jar now: 1$"),
    ("SPA: first write raw 36 200, 0 lines, stored 111", "SPA:", PR("111", r"the cookie's value \(X-XSRF-TOKEN\), 36 chars \(the first write after sign-in\)", "200", "0", "111")),
    ("SPA: masked 96 in the header 403", "SPA:", PR("112", r"the page's value \(X-XSRF-TOKEN\), 96 chars = masked by its length", "403 · " + J403, "1", "111")),
    ("SPA: none 403", "SPA:", PR("115", "none", "403 · " + J403, "1", "113")),
    ("KL: the sign-in's Location / answers 404, no _csrf, nothing set", "KL:", r"^  GET the Location, redirects followed -> 404 <host>/\n  the landing page: hidden _csrf fields 0 · Set-Cookie on its answers:  · XSRF-TOKEN in the jar now: 0$"),
    ("KL: the first write after the landing 403", "KL:", PR("117", r"NO cookie value \(X-XSRF-TOKEN empty\) \(the first write, after the landing\)", "403 · " + J403, "1", "120", r"XSRF-TOKEN=<masked>; Path=/\|")),
    ("OFF: 28 filters", "OFF:", r"^  chain \[any request\]: 28 filters$"),
    ("OFF: tokenless first write 200, stored 116", "OFF:", PR("116", r"none \(the first write after sign-in\)", "200", "0", "116")),
    ("BR: 31 filters", "BR:", r"^  chain \[any request\]: 31 filters$"),
    ("BR: bearer, no token 200, 0 lines", "BR:", r"^   PATCH mealsPerDay=3 as bearer\(Ravi\), NO CSRF token -> 200 · .* · CsrfFilter lines for THIS request: 0$"),
    ("BR: witness mealsPerDay 3", "BR:", r"as bearer\(Ravi\), NO CSRF token -> 200 .*\n   witness: 200 · \{\"name\":\"Ravi\",\"mealsPerDay\":3,"),
    ("BR: Basic, no token 403, 1 line", "BR:", r"^   PATCH mealsPerDay=4 as Ravi by Basic \(same JVM\), NO CSRF token -> 403 · .* · CsrfFilter lines for THIS request: 1$"),
    ("BR: malformed bearer 401 invalid_token", "BR:", r"^   PATCH mealsPerDay=5 as Bearer not\.a\.token, NO CSRF token -> 401 · WWW-Authenticate: Bearer error=\"invalid_token\""),
    ("BR0: 29 filters", "BR0:", r"^  chain \[any request\]: 29 filters$"),
    ("BR0: the bearer token on TiffinBox 403, 1 line", "BR0:", r"^   PATCH mealsPerDay=3 as bearer\(Ravi\), NO CSRF token -> 403 · .* · CsrfFilter lines for THIS request: 1$"),
  ],
  "exercise": [],
  "scan": [
    ("every scan count reads 0 for the four files", None, None),
  ],
}
for sh in ("bash", "zsh"):
    CHECKS["exercise"] += [
      (f"broken FAILS under {sh}", None, rf"^{sh} broken: rc 1 · FAIL \( cookies in the jar after sign-in: 0 · first write: 403 · stored 120 · CsrfFilter lines 1 · tokenless write: 403 · stored 120 · CsrfFilter lines 1 \)$"),
      (f"solution PASSES under {sh}", None, rf"^{sh} solution: rc 0 · PASS \( cookies in the jar after sign-in: 1 · first write: 200 · stored 211 · CsrfFilter lines 0 · tokenless write: 403 · stored 211 · CsrfFilter lines 1 \)$"),
      (f"csrf.disable() REFUSED BY NAME under {sh}", None, rf"^{sh} wrong-off: rc 1 · FAIL \( .*tokenless write: 200 · stored 212 · CsrfFilter lines 0 \) ; REFUSED BY NAME: csrf\.disable\(\) - CSRF off is not a fix \(the tokenless write answered 200\)$"),
      (f"the plain handler REFUSED BY NAME under {sh}", None, rf"^{sh} wrong-plain: rc 1 · FAIL \( cookies in the jar after sign-in: 0 · first write: 403 · .* \) ; REFUSED BY NAME: the plain handler alone - the handler is not the missing cookie \(jar 0, first write 403\)$"),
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
    print(f"chk37: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
