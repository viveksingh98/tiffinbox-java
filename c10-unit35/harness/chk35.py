"""chk35.py — c10-unit35's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk35.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
A core check is a pattern that must be found exactly ONCE in each of the r1, r2, r3 blocks of .r-core.out (the "-- RUN rN" heads), inside
the row set it names (the "-- <label> " head up to the next "-- " head) — so every core fact is x3 by construction; its plant changes the
FIRST match only (r1), so a check that counted fewer than three runs could not stay green. No check is wider than its wording. (Twin of
c10-unit34/harness/chk34.py, its engine unchanged; scan has its own check.)"""
import re, sys

def f403(p): return r"403 · \{\"status\":403,\"error\":\"Forbidden\",\"path\":\"" + re.escape(p) + r"\"\}"
def g(path, who): return r"GET " + re.escape(path) + " as " + who + " -> "
def sec(label, row): return r"^-- " + label + r" .*\n(?:(?!-- ).*\n)*?" + row + "$"
def secp(label, row): return r"^-- " + label + r" .*\n(?:(?!-- ).*\n)*?" + row   # a row read up to a prefix: the plant still hits the prefix
def j(s): return re.escape(s)
C = "/api/v1/customers/"
PRICE403 = r"403 · \{\"detail\":\"only the owner sets a price\",\"status\":403,\"title\":\"Forbidden\"\}"
RAVI120 = j('{"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEG"}')
MEERA = j('{"name":"Meera","mealsPerDay":1,"pricePerMeal":150,"mealType":"NON_VEG"}')
PAUSE = r"POST /api/v1/customers/Meera/pauses\?days=2 as jar -> "
K422 = r"422 · \{\"detail\":\"This Idempotency-Key was first used with a different request\. Use a new key for a new request\.\",\"status\":422,\"title\":\"Idempotency-Key is already used\",\"type\":\"tag:tiffinbox\.example,2026:idempotency-key-reused\"\}"
CHECKS = {
  "build": [
    ("after/ builds offline, Downloading 0", None, r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ builds offline, Downloading 0", None, r"^build before: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("hS builds", None, r"^build hS: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("hC builds", None, r"^build hC: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("hO builds", None, r"^build hO: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("hN builds", None, r"^build hN: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the diff of record: 6 files", None, r"^  files: 6 · added lines"),
    ("rule lines: 0 removed, 5 added; chain 9 -> 14", None, r"^  RULE LINES \(TiffinBoxSecurity, lines holding requestMatchers\): removed 0 · added 5 · rule lines in the chain before 9 after 14$"),
    ("F0: the read line is GET-only; every unit-35 line names its method", None, r"^  GET-only read line \(F0\): the record line carries HttpMethod\.GET: 1 · a unit-35 rule line without a method: 0$"),
    ("the price rule: 9 code lines (8 of the method, 1 the update line), 1 line replaced, TiffinBox's words", None, r"^  THE PRICE RULE \(CustomerPatches\): added code lines \(not // or Javadoc, not blank\) 9 · removed 1 · its refusal words: \"only the owner sets a price\"$"),
    ("the key's caller: 2 code lines naming who, the Javadoc says it", None, r"^  THE KEY'S CALLER \(IdempotencyKeyFilter\): code lines added in fingerprint\(\) 2 · the Javadoc's fingerprint sentence names the signed-in name: 1$"),
    ("tests: 2 files, 6 @Test added, the rewritten test asserts 403", None, r"^  TEST FILES \(apart\): 2 files · @Test methods added 6 · rewritten test: ashaAddsRaviChanges asserts 403 on Asha's customer 1$"),
    ("no migration; the hand-built managers unchanged", None, r"^  migrations: before 9 after 9 · the hand-built managers unchanged: yes$"),
    ("harness trees: O one line, N one line", None, r"^  harness trees vs after/: hC lines changed in TiffinBoxSecurity 0 · hO vs hC 2 line\(s\) · hN vs hC 1 line\(s\)$"),
    ("web jar libs equal before / after (no dependency added)", None, r"^web jar BOOT-INF/lib entries before/ (\d+) after/ \1 · lib names equal: yes$"),
  ],
  "core": [
    ("S10.2: 29 filters before and after", "RUN", r"^-- Bx .*\n.*\n.*\n  chain \[any request\]: 29 filters\n.*\n.*\n  chain \[any request\]: 29 filters$"),
    ("S10.2: chain line byte-equal", "RUN", r"^  chain line byte-equal before / after: yes$"),
    ("S10.2: WARN lines equal by text", "RUN", r"^  Bx vs Aa WARN / ERROR lines by text \(full logger names\): lines (\d+) vs \1 · differing lines 0$"),
    ("S10.2: 0 from a logger under org.springframework.security", "RUN", r"^  of them from a logger under org\.springframework\.security \(full name\): 0 \(Bx: 0\)$"),
    ("S R1: Ravi reads Meera's record (her price) 200", "RUN", sec("S", g(C + "Meera", "Ravi") + "200 · " + MEERA)),
    ("C R1: Ravi refused Meera's record 403", "RUN", sec("C", g(C + "Meera", "Ravi") + f403(C + "Meera"))),
    ("C R1: Ravi's own record 200", "RUN", sec("C", g(C + "Ravi", "Ravi") + "200 · " + RAVI120)),
    ("C R1: Asha reads Meera's 200", "RUN", sec("C", g(C + "Meera", "Asha") + "200 · " + MEERA)),
    ("S R1: Ravi reads the old list 200", "RUN", secp("S", g("/customers", "Ravi") + r"200 · \[")),
    ("C R1: Ravi refused the old list 403", "RUN", sec("C", g("/customers", "Ravi") + f403("/customers"))),
    ("C R1: Ravi still lists every customer on /api/v1/customers 200 (OPEN)", "RUN", secp("C", g("/api/v1/customers", "Ravi") + r"200 · \[\{\"name\":\"Meera\"")),
    ("S R2: 7 of 8 writing handlers ran as Ravi", "RUN", sec("S", r"   R2 COUNT \(ev35, by command over the eight status lines above\): ran \(a 2xx or the form's 302\) 7 of 8 · refused 403 1")),
    ("C R2: 0 of 8 ran, 8 refused", "RUN", sec("C", r"   R2 COUNT \(ev35, by command over the eight status lines above\): ran \(a 2xx or the form's 302\) 0 of 8 · refused 403 8")),
    ("S R2: Ravi adds Zed 201, insert customer, Asha reads Zed 200", "RUN", sec("S", r"POST /customers as jar -> 201 · Location: http://<host>/customers/Zed · .*\n   counted: statements 1 \| 1x insert customer\n   witness: Asha GET /api/v1/customers/Zed -> 200")),
    ("C R2: Ravi's POST /customers 403, 0 statements, Zed 404", "RUN", sec("C", r"POST /customers as jar -> " + f403("/customers") + r"\n   counted: statements 0\n   witness: Asha GET /api/v1/customers/Zed -> 404")),
    ("S R2 hook: Ravi's own price 200, stored 1 (read by Asha)", "RUN", sec("S", r"PATCH /api/v1/customers/Ravi as jar -> 200 · .*\"pricePerMeal\":1,.*\n   counted: statements 3 \| 2x select customer \| 1x update customer\n   witness: Ravi's row read by Asha: " + j('{"name":"Ravi","mealsPerDay":2,"pricePerMeal":1,"mealType":"VEG"}'))),
    ("C R2 hook: Ravi's own price 403 (TiffinBox's words), no update, stored 120 - merge patch and JSON Patch", "RUN", secp("C", (r"PATCH /api/v1/customers/Ravi as jar -> " + PRICE403 + r"\n   counted: statements 2 \| 2x select customer\n   witness: Ravi's row read by Asha: " + RAVI120 + r"\n") * 2 + r"POST")),
    ("S R2: Ravi pauses Meera with his own key 201, insert pause", "RUN", sec("S", r"   witness: Ravi's row read by Asha: .*\"pricePerMeal\":2,.*\n" + PAUSE + r"201 · .*\n   counted: statements 4 \| 1x insert idempotency_key \| 1x update idempotency_key \| 1x insert pause \| 1x select customer")),
    ("S R2: Ravi starts a run 202", "RUN", secp("S", r"   counted: statements 4 \| .*\nPOST /api/v1/billing-runs as jar -> 202 · Location: http://<host>/api/v1/billing-runs/<id> · <the body")),
    ("C R2: Ravi's run 403", "RUN", sec("C", r"POST /api/v1/billing-runs as jar -> " + f403("/api/v1/billing-runs"))),
    ("C R3: Ravi's own meal type 200, stored VEGAN", "RUN", sec("C", r" R3 .*\nPATCH /api/v1/customers/Ravi as jar -> 200 · .*\n   witness: Ravi's row read by Asha: " + j('{"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEGAN"}'))),
    ("C R3: Ravi on Meera's row 403, unchanged", "RUN", sec("C", r"  unit 06's shape .*\nPATCH /api/v1/customers/Meera as jar -> " + f403(C + "Meera") + r"\n   witness: Meera's row read by Asha: " + MEERA)),
    ("S R3: Ravi on Meera's row 200, stored", "RUN", secp("S", r"  unit 06's shape .*\nPATCH /api/v1/customers/Meera as jar -> 200 · " + j('{"name":"Meera","mealsPerDay":2,'))),
    ("O R3: Ravi's own meal type 403 (the wrong solution)", "RUN", sec("O", r" R3 .*\nPATCH /api/v1/customers/Ravi as jar -> " + f403(C + "Ravi") + r"\n   witness: Ravi's row read by Asha: " + RAVI120)),
    ("O R6: unit 32's rename refused 403, Ravindra 404", "RUN", sec("O", r"PATCH /api/v1/customers/Ravi as jar -> " + f403(C + "Ravi") + r"\n   witness: Asha GET /api/v1/customers/Ravindra -> 404 · /Ravi -> 200")),
    ("C R6: unit 32's rename 200, Ravindra 200, Ravi 404", "RUN", sec("C", r" R6 .*\nPATCH /api/v1/customers/Ravi as jar -> 200 · .*\n   witness: Asha GET /api/v1/customers/Ravindra -> 200 · /Ravi -> 404")),
    ("S R4: Ravi reads Asha's run 200 with every bill", "RUN", secp("S", g("/api/v1/billing-runs/<id>", "Ravi") + r"200 · \{\"id\":\"<id>\",\"state\":\"SUCCEEDED\",\"bills\":\{")),
    ("C R4: Ravi refused the run 403", "RUN", sec("C", g("/api/v1/billing-runs/<id>", "Ravi") + f403("/api/v1/billing-runs/<id>"))),
    ("C R4: Asha reads her run 200", "RUN", sec("C", g("/api/v1/billing-runs/<id>", "Ravi") + f403("/api/v1/billing-runs/<id>") + "\n" + g("/api/v1/billing-runs/<id>", "Asha") + r"200 · \{\"id\":\"<id>\",\"state\":\"SUCCEEDED\",\"bills\":\{\"Meera\":180,\"Priya\":3600,\"Ravi\":7200,\"Sunil\":9000\}\}")),
    ("S R5: Ravi with Meera's key gets her stored answer, 1 statement", "RUN", sec("S", r"  Ravi, Meera's key:\n" + PAUSE + r"201 · .*\n   counted: statements 1 \| 1x select idempotency_key")),
    ("C R5: Ravi with Meera's key 403, 0 statements", "RUN", sec("C", r"  Ravi, Meera's key:\n" + PAUSE + f403("/api/v1/customers/Meera/pauses") + r"\n   counted: statements 0")),
    ("S R5: Ravi with his own key pauses Meera 201, insert pause", "RUN", secp("S", r"  Ravi, his own key \"b-k2\":\n" + PAUSE + r"201 · .*\n   counted: statements 4 \| .*1x insert pause")),
    ("C R5: Asha replaying Meera's key 422 (TiffinBox's words), 1 statement", "RUN", sec("C", r"  Asha \(the owner, allowed on Meera's pauses\), Meera's key:\n" + PAUSE + K422 + r"\n   counted: statements 1 \| 1x select idempotency_key")),
    ("N R5: Asha replaying Meera's key gets Meera's stored pause 201, 1 statement", "RUN", sec("N", r"  Asha \(the owner, allowed on Meera's pauses\), Meera's key:\n" + PAUSE + r"201 · .*\"customer\":\"Meera\".*\n   counted: statements 1 \| 1x select idempotency_key")),
    ("C R5: Meera's own repeat replays, 1 statement", "RUN", sec("C", r"  Meera repeats her own request with her key:\n" + PAUSE + r"201 · .*\n   counted: statements 1 \| 1x select idempotency_key")),
    ("C R5: the pause read by its id: Ravi 403", "RUN", secp("C", r"GET /api/v1/customers/Meera/pauses/\d+ as Ravi -> 403 ")),
    ("S R5: the pause read by its id: Ravi 200", "RUN", secp("S", r"GET /api/v1/customers/Meera/pauses/\d+ as Ravi -> 200 ")),
    ("S K35: Kiran reads Meera's record 200", "RUN", secp("S", g(C + "Meera", "Kiran") + "200 ")),
    ("C K35: Kiran refused Meera's record, the old list, the run, the pause 403", "RUN", secp("C", g(C + "Meera", "Kiran") + r"403 .*\n.*\n" + g("/customers", "Kiran") + r"403 .*\n.*\n" + g("/api/v1/billing-runs/<id>", "Kiran") + r"403 .*\n.*\n" + r"GET /api/v1/customers/Meera/pauses/\d+ as Kiran -> 403 ")),
    ("C K35: Kiran's pause on Meera 403, 0 statements", "RUN", sec("C", r"POST /api/v1/customers/Meera/pauses\?days=1 as jar -> " + f403("/api/v1/customers/Meera/pauses") + r"\n   counted: statements 0")),
    ("S K35: Kiran pauses Meera 201", "RUN", secp("S", r"POST /api/v1/customers/Meera/pauses\?days=1 as jar -> 201 ")),
    ("C L35: Ravi lists every customer (OPEN)", "RUN", sec("C", r"GET /api/v1/customers as Ravi -> 200 · names in the body: Meera Priya Ravi Sunil")),
    ("C L35: Kiran lists every customer (OPEN)", "RUN", sec("C", r"GET /api/v1/customers as Kiran -> 200 · names in the body: Meera Priya Ravi Sunil")),
    ("C E35: unit 34's /kitchen rows hold", "RUN", sec("C", r" E35 \(added\) unit 34's /kitchen rows on this tree: 200 Kiran · 200 Asha · 403 Ravi")),
    ("C Y1: a tokenless PATCH is CsrfFilter's 403, row unchanged", "RUN", sec("C", r" Y1 .*\nPATCH /api/v1/customers/Ravindra as jar -> " + f403(C + "Ravindra") + r"\n   witness: Ravindra's row read by Asha: " + j('{"name":"Ravindra","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEGAN"}'))),
  ],
  "exercise": [
    ("broken FAIL under bash (price 200, stored 1)", None, r"^bash broken: rc 1 · FAIL \( Ravi's own price 200, stored 1 · Ravi's own meal type 200, stored VEGAN · Ravi on Meera's row 403 · Asha sets Meera's price 200 \)$"),
    ("broken FAIL under zsh -f", None, r"^zsh broken: rc 1 · FAIL \( Ravi's own price 200, stored 1 · Ravi's own meal type 200, stored VEGAN · Ravi on Meera's row 403 · Asha sets Meera's price 200 \)$"),
    ("solution PASS under bash", None, r"^bash solution: rc 0 · PASS \( Ravi's own price 403, stored 120 · Ravi's own meal type 200, stored VEGAN · Ravi on Meera's row 403 · Asha sets Meera's price 200 \)$"),
    ("solution PASS under zsh -f", None, r"^zsh solution: rc 0 · PASS \( Ravi's own price 403, stored 120 · Ravi's own meal type 200, stored VEGAN · Ravi on Meera's row 403 · Asha sets Meera's price 200 \)$"),
    ("refused (owner-only PATCH): fails by behaviour, then named, under bash", None, r"^bash refused: rc 1 · FAIL \( Ravi's own price 403, stored 120 · Ravi's own meal type 403, stored VEG · Ravi on Meera's row 403 · Asha sets Meera's price 200 \) ; REFUSED BY NAME: the PATCH line made owner-only - Ravi's own meal type: 403 \(the card: keep Ravi changing his own meal type\)$"),
    ("refused: the same under zsh -f", None, r"^zsh refused: rc 1 · FAIL \( Ravi's own price 403, stored 120 · Ravi's own meal type 403, stored VEG · Ravi on Meera's row 403 · Asha sets Meera's price 200 \) ; REFUSED BY NAME: the PATCH line made owner-only - Ravi's own meal type: 403 \(the card: keep Ravi changing his own meal type\)$"),
    ("nearmiss (PATCH line removed): opens Meera's row, named, under bash", None, r"^bash nearmiss: rc 1 · FAIL \( Ravi's own price 403, stored 120 · Ravi's own meal type 200, stored VEGAN · Ravi on Meera's row 200 · Asha sets Meera's price 200 \) ; REFUSED BY NAME: the fix opens Meera's row to Ravi - Ravi on Meera's row: 200$"),
    ("nearmiss: the same under zsh -f", None, r"^zsh nearmiss: rc 1 · FAIL \( Ravi's own price 403, stored 120 · Ravi's own meal type 200, stored VEGAN · Ravi on Meera's row 200 · Asha sets Meera's price 200 \) ; REFUSED BY NAME: the fix opens Meera's row to Ravi - Ravi on Meera's row: 200$"),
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
    print(f"chk35: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
