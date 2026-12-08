"""chk34.py — c10-unit34's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk34.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
A core check is a pattern that must be found exactly ONCE in each of the r1, r2, r3 blocks of .r-core.out (the "-- RUN rN" heads), inside
the row set it names (the "-- <label> " head up to the next "-- " head) — so every core fact is x3 by construction; its plant changes the
FIRST match only (r1), so a check that counted fewer than three runs could not stay green. No check is wider than its wording. (Twin of
c10-unit33/harness/chk33.py; scan has its own check.)"""
import re, sys

def f403(p): return r"403 · \{\"status\":403,\"error\":\"Forbidden\",\"path\":\"" + re.escape(p) + r"\"\}"
def g(path, who): return r"GET " + re.escape(path) + " as " + who + " -> "
def sec(label, row): return r"^-- " + label + r" .*\n(?:(?!-- ).*\n)*?" + row + "$"
KIT = r"200 · \{\"ordersCooked\":120,\"ordersValue\":24300\}"
CUST = "/api/v1/customers/"
def h(label, who, path, ok, body):
    return sec(label, g(path, who) + (r"200 · " + re.escape(body) if ok else f403(path)))
CHECKS = {
  "build": [
    ("after/ builds offline, Downloading 0", None, r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ builds offline, Downloading 0", None, r"^build before: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the harness tree builds offline, Downloading 0", None, r"^build harness: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the diff of record: 7 files", None, r"^  files: 7 · added lines"),
    ("rule lines: one removed (the owner line with /kitchen), two added (the owner line without it, the kitchen line)", None,
     r"^  RULE LINES \(TiffinBoxSecurity\.java, lines holding requestMatchers\): removed 1 · added 2 · rule lines in the chain before 8 after 9$"),
    ("the hierarchy bean: 4 code lines, one of them the hierarchy", None, r"^  THE HIERARCHY BEAN \(TiffinBoxSecurity\.java\): added code lines \(not // or Javadoc, not blank\) 4 · of them the hierarchy itself \(fromHierarchy\): 1$"),
    ("the migration: one V9 file, one INSERT row (Kiran, KITCHEN), no password column", None,
     r"^  MIGRATION ROWS: V9 files 1 · INSERT statements in V9 1 · its row: INSERT INTO app_user \(username, authority\) VALUES \('Kiran', 'KITCHEN'\); · .* · password_hash in its column list 0$"),
    ("test files apart: 4 files", None, r"^  TEST FILES \(apart\): 4 files · "),
    ("both ITs' history lines carry V9", None, r"^  the ITs' history lines in after/: 1 CustomerEntityRepositoryIT · 1 CustomerAggregatesIT$"),
    ("the hand-built managers unchanged", None, r"^  the hand-built managers in after/ unchanged from before/: ownerWithTwoFactors\(\) \+ billOwner\(\) bodies equal: yes$"),
    ("web jar libs equal before / after (no dependency added)", None, r"^web jar BOOT-INF/lib entries before/ (\d+) after/ \1 · lib names equal: yes$"),
  ],
  "core": [
    ("Bx: before/, /kitchen on the owner line: Asha 200", "RUN", h("Bx", "Asha", "/kitchen", True, '{"ordersCooked":120,"ordersValue":24300}')),
    ("Bx: before/, Ravi 403", "RUN", h("Bx", "Ravi", "/kitchen", False, "")),
    ("Bx: before/ has no Kiran: 401", "RUN", sec("Bx", g("/kitchen", "Kiran") + r"401 · WWW-Authenticate: Basic realm=\"Realm\", charset=\"UTF-8\" · \{\"status\":401,\"error\":\"Unauthorized\",\"path\":\"/kitchen\"\}")),
    ("Aa H3 (shipped): Kiran /kitchen 200 with the orders value", "RUN", sec("Aa", g("/kitchen", "Kiran") + KIT)),
    ("Aa H3: Kiran /revenue 403", "RUN", h("Aa", "Kiran", "/revenue", False, "")),
    ("Aa H3: Kiran /dashboard 403", "RUN", h("Aa", "Kiran", "/dashboard", False, "")),
    ("Aa H3 hook: Asha /kitchen 200 (the bean)", "RUN", sec("Aa", g("/kitchen", "Asha") + KIT)),
    ("Aa H3: Asha /revenue 200", "RUN", sec("Aa", g("/revenue", "Asha") + r"200 · \{\"monthRevenue\":24300\}")),
    ("Aa H3: Ravi /kitchen 403", "RUN", h("Aa", "Ravi", "/kitchen", False, "")),
    ("Aa (3): Kiran reads Meera's record (her price) 200", "RUN", sec("Aa", g(CUST + "Meera", "Kiran") + r"200 · \{\"name\":\"Meera\",\"mealsPerDay\":1,\"pricePerMeal\":150,\"mealType\":\"NON_VEG\"\}")),
    ("Aa (3): Kiran reads Course 9's list (every price) 200", "RUN", sec("Aa", g("/customers", "Kiran") + r"200 · \[\{\"name\":\"Meera\".*\"pricePerMeal\":100,\"mealType\":\"VEG\"\}\]")),
    ("Aa (3): Asha starts a run (202, CSRF token sent)", "RUN", sec("Aa", r"POST /api/v1/billing-runs as jar -> 202 · Location: http://<host>/api/v1/billing-runs/<id> · <the body: the run as started>")),
    ("Aa (3): Kiran reads Asha's run (every bill) 200", "RUN", sec("Aa", g("/api/v1/billing-runs/<id>", "Kiran") + r"200 · \{\"id\":\"<id>\",\"state\":\"SUCCEEDED\",\"bills\":\{\"Meera\":4500,\"Priya\":3600,\"Ravi\":7200,\"Sunil\":9000\}\}")),
    ("Aa unit 32 billOwner(): Asha 200 (CSV)", "RUN", sec("Aa", g(CUST + "Meera/bill", "Asha") + r"200 · <626 bytes; first line: day,customer,meals,price per meal,amount>")),
    ("Aa unit 32 billOwner(): Ravi 403", "RUN", h("Aa", "Ravi", CUST + "Meera/bill", False, "")),
    ("Aa unit 12 ownerWithTwoFactors(): Asha with two factors 200", "RUN", sec("Aa", r"GET /actuator/prometheus as jar -> 200 · <N bytes \(a metrics page; size varies\); first line: # HELP application_ready_time_seconds Time taken for the application to be ready>")),
    ("Aa unit 12 ownerWithTwoFactors(): Ravi 403", "RUN", h("Aa", "Ravi", "/actuator/prometheus", False, "")),
    ("Aa: the 403s answered by AccessDeniedHandlerImpl (DEBUG, full logger name)", "RUN", sec("Aa", r"    \d+ org\.springframework\.security\.web\.access\.AccessDeniedHandlerImpl : Responding with 403 status code")),
    ("Hs whoami: Kiran [FACTOR_PASSWORD, KITCHEN] with the bean", "RUN", sec("Hs", g("/probe/s5b/whoami", "Kiran") + r"200 · Kiran \[FACTOR_PASSWORD, KITCHEN\]")),
    ("Hs whoami: Asha [FACTOR_PASSWORD, OWNER] with the bean", "RUN", sec("Hs", g("/probe/s5b/whoami", "Asha") + r"200 · Asha \[FACTOR_PASSWORD, OWNER\]")),
    ("H0 whoami: Asha [FACTOR_PASSWORD, OWNER] without the bean (unchanged)", "RUN", sec("H0", g("/probe/s5b/whoami", "Asha") + r"200 · Asha \[FACTOR_PASSWORD, OWNER\]")),
    ("H0 whoami: Kiran [FACTOR_PASSWORD, KITCHEN] without the bean (unchanged)", "RUN", sec("H0", g("/probe/s5b/whoami", "Kiran") + r"200 · Kiran \[FACTOR_PASSWORD, KITCHEN\]")),
    ("H0: no bean, the request rule asking CUSTOMER refuses Asha", "RUN", h("H0", "Asha", "/probe/s5b/h/req", False, "")),
    ("H0: no bean, the method refuses Asha", "RUN", h("H0", "Asha", "/probe/s5b/h/m", False, "")),
    ("H0: Ravi passes the request rule", "RUN", h("H0", "Ravi", "/probe/s5b/h/req", True, "request hasAuthority(CUSTOMER) passed")),
    ("H3b hook: no bean, Asha /kitchen 403", "RUN", sec("H0", r" H3b .*\n" + g("/kitchen", "Kiran") + KIT + "\n" + g("/kitchen", "Asha") + f403("/kitchen"))),
    ("H3b: Asha keeps /revenue 200", "RUN", sec("H0", g("/revenue", "Asha") + r"200 · \{\"monthRevenue\":24300\}")),
    ("K: hasAnyAuthority, no bean: Asha /kitchen 200", "RUN", sec("K", g("/kitchen", "Asha") + KIT)),
    ("K: Kiran 200, Ravi 403, Kiran /revenue 403", "RUN", sec("K", g("/kitchen", "Kiran") + KIT + "\n" + g("/kitchen", "Ravi") + f403("/kitchen") + "\n" + g("/revenue", "Kiran") + f403("/revenue"))),
    ("H1: OWNER > CUSTOMER: Asha 200 at the request rule", "RUN", h("H1", "Asha", "/probe/s5b/h/req", True, "request hasAuthority(CUSTOMER) passed")),
    ("H1: Asha 200 at the method", "RUN", h("H1", "Asha", "/probe/s5b/h/m", True, "method hasAuthority(CUSTOMER) passed")),
    ("H1: the hand-built manager ignores the bean: Asha 403", "RUN", h("H1", "Asha", "/probe/s5b/h/manual", False, "")),
    ("H1: Ravi does not climb: /revenue 403", "RUN", h("H1", "Ravi", "/revenue", False, "")),
    ("H1: 29 filters, 0 Spring Security WARN / ERROR lines", "RUN", sec("H1", r"  chain \[any request\]: 29 filters\n  WARN/ERROR lines under org\.springframework\.security \(full logger name\): 0")),
    ("H2: the prefix form: Asha 403 at the request rule", "RUN", h("H2", "Asha", "/probe/s5b/h/req", False, "")),
    ("H2: the prefix form: Asha 403 at the method", "RUN", h("H2", "Asha", "/probe/s5b/h/m", False, "")),
    ("H4: declared handler: Asha 200 at the request rule", "RUN", h("H4", "Asha", "/probe/s5b/h/req", True, "request hasAuthority(CUSTOMER) passed")),
    ("H4: declared handler, bean not set on it: Asha 403 at the method", "RUN", h("H4", "Asha", "/probe/s5b/h/m", False, "")),
    ("H5: the handler given the bean: Asha 200 at the method", "RUN", h("H5", "Asha", "/probe/s5b/h/m", True, "method hasAuthority(CUSTOMER) passed")),
    ("W: the prefix form for KITCHEN: Asha /kitchen 403", "RUN", h("W", "Asha", "/kitchen", False, "")),
    ("W: Kiran still 200", "RUN", sec("W", g("/kitchen", "Kiran") + KIT)),
    ("S10.2: 29 filters before and after", "RUN", r"^-- Bx .*\n.*\n.*\n  chain \[any request\]: 29 filters\n(?:.*\n)*?-- Aa .*\n.*\n.*\n  chain \[any request\]: 29 filters$"),
    ("S10.2: the chain line byte-equal before / after and on th", "RUN", r"^  chain line byte-equal before / after: yes · after / th default: yes$"),
    ("S10.2: WARN lines equal by text, none from Spring Security", "RUN", r"^  Bx vs Aa WARN / ERROR lines by text \(full logger names\): lines (\d+) vs \1 · differing lines 0$"),
    ("S10.2: 0 from a logger under org.springframework.security", "RUN", r"^  of them from a logger under org\.springframework\.security \(full name\): 0 \(Bx: 0\)$"),
  ],
  "exercise": [
    ("broken FAIL under bash (Asha 403)", None, r"^bash broken: rc 1 · FAIL \( Kiran /kitchen 200 · Asha /kitchen 403 · Kiran /revenue 403 · Ravi /kitchen 403 · the /kitchen rule untouched \)$"),
    ("broken FAIL under zsh -f", None, r"^zsh broken: rc 1 · FAIL \( Kiran /kitchen 200 · Asha /kitchen 403 · Kiran /revenue 403 · Ravi /kitchen 403 · the /kitchen rule untouched \)$"),
    ("solution PASS under bash", None, r"^bash solution: rc 0 · PASS \( Kiran /kitchen 200 · Asha /kitchen 200 · Kiran /revenue 403 · Ravi /kitchen 403 · the /kitchen rule untouched \)$"),
    ("solution PASS under zsh -f", None, r"^zsh solution: rc 0 · PASS \( Kiran /kitchen 200 · Asha /kitchen 200 · Kiran /revenue 403 · Ravi /kitchen 403 · the /kitchen rule untouched \)$"),
    ("refused: fails by behaviour (Asha 403), then named, under bash", None, r"^bash refused: rc 1 · FAIL \( Kiran /kitchen 200 · Asha /kitchen 403 · Kiran /revenue 403 · Ravi /kitchen 403 · the /kitchen rule untouched \) ; REFUSED BY NAME: the docs' prefix form withDefaultRolePrefix\(\)\.role\(\"OWNER\"\)\.implies\(\"KITCHEN\"\) - Asha's /kitchen: 403$"),
    ("refused: the same under zsh -f", None, r"^zsh refused: rc 1 · FAIL \( Kiran /kitchen 200 · Asha /kitchen 403 · Kiran /revenue 403 · Ravi /kitchen 403 · the /kitchen rule untouched \) ; REFUSED BY NAME: the docs' prefix form withDefaultRolePrefix\(\)\.role\(\"OWNER\"\)\.implies\(\"KITCHEN\"\) - Asha's /kitchen: 403$"),
    ("nearmiss (hasAnyAuthority): every request passes, refused by the rule test, under bash", None, r"^bash nearmiss: rc 1 · FAIL \( Kiran /kitchen 200 · Asha /kitchen 200 · Kiran /revenue 403 · Ravi /kitchen 403 · the /kitchen rule changed \) ; REFUSED BY NAME: the /kitchen rule widened with hasAnyAuthority \(the card: without touching the /kitchen rule\) - Asha's /kitchen: 200$"),
    ("nearmiss: the same under zsh -f", None, r"^zsh nearmiss: rc 1 · FAIL \( Kiran /kitchen 200 · Asha /kitchen 200 · Kiran /revenue 403 · Ravi /kitchen 403 · the /kitchen rule changed \) ; REFUSED BY NAME: the /kitchen rule widened with hasAnyAuthority \(the card: without touching the /kitchen rule\) - Asha's /kitchen: 200$"),
    ("broken is NOT named as a wrong solution", None, None),
  ],
  "scan": [
    ("every scan count reads 0 for the four files", None, None),
  ],
}

def blocks(t):
    return [m.group(0) for m in re.finditer(r"^-- RUN r[123]\n(?:(?!-- RUN ).*\n?)*", t, re.M)]

def ok_core(t, pat):
    bs = blocks(t)
    return len(bs) == 3 and all(len(re.findall(pat, b, re.M)) == 1 for b in bs)

def run(name, t):
    out = []
    for label, kind, pat in CHECKS[name]:
        if label == "broken is NOT named as a wrong solution":
            ok = re.search(r"^(bash|zsh) broken: ", t, re.M) is not None and re.search(r"^(bash|zsh) broken: .*REFUSED BY NAME", t, re.M) is None
        elif label == "every scan count reads 0 for the four files":
            rows = re.findall(r"^  (\.r-build\.out|\.r-core\.out|\.r-exercise\.out|README\.md): (.*)$", t, re.M)
            ok = len(rows) == 4 and all(set(re.findall(r" (\d+)(?: ·|$)", r[1])) == {"0"} for r in rows)
        elif kind:
            ok = ok_core(t, pat)
        else:
            ok = re.search(pat, t, re.M) is not None
        out.append((label, ok))
    return out

SPECIAL = {"broken is NOT named as a wrong solution": ("\nbash broken: rc 1 · FAIL", "\nbash broken: rc 1 · REFUSED BY NAME FAIL"),
           "every scan count reads 0 for the four files": ("  README.md: 40+ URL-safe run 0", "  README.md: 40+ URL-safe run 1")}

def plant(name, label, t):
    if label in SPECIAL:
        a, b = SPECIAL[label]; return t.replace(a, b, 1)
    pat = [p for l, k, p in CHECKS[name] if l == label][0]
    def f(m):
        s = m.group(0); i = len(s) - 1
        while i > 0 and not s[i].isalnum(): i -= 1   # change the last letter or digit of the FIRST match
        return s[:i] + ("7" if s[i] != "7" else "8") + s[i + 1:]
    return re.sub(pat, f, t, count=1, flags=re.M)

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
    print(f"chk34: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
