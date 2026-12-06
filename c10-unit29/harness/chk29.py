"""chk29.py — c10-unit29's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk29.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
Every check reads a line the capture printed; no check is wider than its wording."""
import re, sys

def has(t, pat): return re.search(pat, t, re.M) is not None

CHECKS = {
  "build": [
    ("after/ and the harness tree and S1's tree build offline, Downloading 0", r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the harness tree builds", r"^build harness: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("S1's tree builds", r"^build s1: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the edit set is one test file + the README note, nothing removed", r"^before -> after \(diff -ruN\): files 2 · removed lines \(\^-\[\^-\]\): 0$"),
    ("main sources unchanged", r"^tiffinbox-\*/src/main in before/ and after/: same \(each module diffed with its test folders excluded\)$"),
    ("the jar's three refusal strings, read off the jar", r"^  read off the jar: Can't configure anyRequest after itself \| Can't configure dispatcherTypeMatchers after anyRequest \| Can't configure requestMatchers after anyRequest \(spring-security-config-7\.1\.3\.jar, AbstractRequestMatcherRegistry\.class\)$"),
  ],
  "census": [
    ("the access change named", r"^  the access change: --management\.endpoints\.web\.exposure\.include=health,mappings,prometheus \(run setting\) · shipped: include: health,prometheus$"),
    ("/actuator/mappings read with two factors", r"^  GET /actuator/mappings as Asha \(two factors\) -> 200 application/vnd\.spring-boot\.actuator\.v3\+json$"),
    ("Ravi refused the mappings", r"^  GET /actuator/mappings as Ravi -> 403 "),
    ("route sources", r"^route sources: dispatcher-servlet rows 47 \(handler-method rows 37 · resource / other rows 10\) · servlets 1 · servlet filters 10$"),
    ("TRACE 27", r"^TRACE rows \(method set, path\) read off RequestMappingHandlerMapping in the same JVM's log: 27$"),
    ("37 = 33 + 4", r"^handler-method rows: 37 = distinct \(methods, path\) 33 \+ produces/consumes variants 4$"),
    ("33 = 27 + 6, 0 TRACE-only", r"^distinct handler \(methods, path\) in the TRACE set: 27 · not in the TRACE set: 6 · TRACE rows with no mapping row: 0$"),
    ("S1's 46 equal field for field", r"^rows equal field for field \(controller, methods, pattern, method name, consumes, produces\): 46$"),
    ("one row added since S1", r"^  only in the anchor's read \(added since S1\): POST /account/sessions/end-all -> TiffinBoxSessions\.endAll"),
    ("nothing only in S1", None),
    ("the census sentence: 20 paths, 3 refuse Ravi, 17 equal", r"^Spring MVC's own GET handler rows \(not /actuator, not /error\): 21 · distinct paths 20 · Ravi refused 3 paths: /dashboard, /kitchen, /revenue · Ravi = Asha \(password\) 17 paths$"),
    ("resource rows answer Ravi as Asha", r"^resource-handler rows: 10 · Ravi = Asha \(password\) on all: True"),
  ],
  "core": [
    ("A: Ravi 403 on /revenue", r"^GET /revenue as Ravi -> 403 · \{\"status\":403,\"error\":\"Forbidden\",\"path\":\"/revenue\"\}$"),
    ("C: Ravi 200 on /revenue (the plant)", r"^-- C plant.*\n(?:.*\n){1,2}GET /revenue as Ravi -> 200 · \{\"monthRevenue\":24300\}"),
    ("Dc: Ravi 403 (the control)", r"^-- Dc control.*\n(?:.*\n){1,2}GET /revenue as Ravi -> 403 "),
    ("W: the literal wrong solution, Ravi still 200", r"^-- W the literal wrong solution.*\n(?:.*\n){1,2}GET /revenue as Ravi -> 200 · \{\"monthRevenue\":24300\}"),
    ("29 filters in A, C, Dc, W", r"^  chain \[[^]]*\]: 29 filters$"),
    ("C's warnings = A's by text", r"^  C vs A: lines (\d+) vs \1 · differing lines 0$"),
    ("W's warnings = A's by text", r"^  W vs A: lines (\d+) vs \1 · differing lines 0$"),
    ("no Spring Security logger among A's warnings", r"^  of them from a logger under org\.springframework\.security \(o\.s\.s\.\*\): 0$"),
    ("loud: anyRequest first stops the start", r"^    java\.lang\.IllegalStateException: Can't configure dispatcherTypeMatchers after anyRequest$"),
    ("by-customer: the chain lets Ravi through (exact matcher)", r"^GET /revenue/by-customer as Ravi -> 404 .*\n     log: DEBUG o\.s\.security\.web\.FilterChainProxy +: Secured GET /revenue/by-customer$"),
    ("the ; 400 is the firewall's, by logger", r"^GET /revenue;x=1 as Ravi -> 400 (?:.*\n){1,2}     log: DEBUG s\.s\.w\.f\.HttpStatusRequestRejectedHandler : Rejecting request due to: The request was rejected because the URL contained a potentially malicious String \";\"$"),
    ("the /./ 400 is the firewall's (not normalized)", r"^GET /\./revenue as Ravi -> 400 (?:.*\n){1,2}     log: DEBUG s\.s\.w\.f\.HttpStatusRequestRejectedHandler : Rejecting request due to: The request was rejected because the URL was not normalized\.$"),
    ("%2F is Tomcat's page", r"^GET /revenue%2F as Ravi -> 400 · <\d+ bytes; first line: <!doctype html><html lang=\"en\"><head><title>HTTP Status 400"),
  ],
  "exercise": [
    ("broken FAIL under bash", r"^bash broken: rc 1 · FAIL \( Ravi /revenue 200"),
    ("broken FAIL under zsh -f", r"^zsh broken: rc 1 · FAIL \( Ravi /revenue 200"),
    ("solution PASS under bash", r"^bash solution: rc 0 · PASS \( Ravi /revenue 403 /kitchen 403 /dashboard 403 · Asha /revenue 200 \)$"),
    ("solution PASS under zsh -f", r"^zsh solution: rc 0 · PASS \( Ravi /revenue 403 /kitchen 403 /dashboard 403 · Asha /revenue 200 \)$"),
    ("refused by name under bash", r"^bash refused: rc 1 · FAIL \( Ravi /revenue 200 .* ; REFUSED BY NAME: a second owner line below"),
    ("refused by name under zsh -f", r"^zsh refused: rc 1 · FAIL \( Ravi /revenue 200 .* ; REFUSED BY NAME: a second owner line below"),
    ("broken is NOT named as the wrong solution", None),
  ],
}

def run(name, t):
    out = []
    for label, pat in CHECKS[name]:
        if label == "nothing only in S1": ok = not has(t, r"^  only in S1's read:")
        elif label == "29 filters in A, C, Dc, W": ok = len(re.findall(r"^  chain \[[^]]*\]: 29 filters$", t, re.M)) == 4 and len(re.findall(r"^  chain ", t, re.M)) == 4
        elif label == "broken is NOT named as the wrong solution": ok = not has(t, r"^(bash|zsh) broken: .*REFUSED BY NAME")
        else: ok = has(t, pat)
        out.append((label, ok))
    return out

# one plant per check: (capture, check label, regex, replacement) — applied to the capture's text; the named check must go red
PLANTS = []
for name, lst in CHECKS.items():
    for label, pat in lst:
        PLANTS.append((name, label))
SPECIAL = {"nothing only in S1": ("\nrows equal", "\n  only in S1's read: GET /x -> X.y consumes - produces -\nrows equal"),
           "broken is NOT named as the wrong solution": ("\nbash broken: rc 1 · FAIL", "\nbash broken: rc 1 · REFUSED BY NAME FAIL")}

def plant(name, label, t):
    if label in SPECIAL:
        a, b = SPECIAL[label]; return t.replace(a, b, 1)
    pat = dict(CHECKS[name])[label]
    def f(m):
        s = m.group(0)
        # change the matched text's last character (every match: no second line may keep the check green)
        i = len(s) - 1
        return s[:i] + ("7" if s[i] != "7" else "8") + s[i + 1:]
    return re.sub(pat, f, t, flags=re.M)

def main(d):
    bad = 0; n = 0
    for name in CHECKS:
        t = open(f"{d}/.r-{name}.out").read()
        for label, ok in run(name, t):
            n += 1; print(f"{'ok ' if ok else 'RED'} {name}: {label}"); bad += not ok
    red = 0
    for name, label in PLANTS:
        t = open(f"{d}/.r-{name}.out").read(); p = plant(name, label, t)
        r = dict(run(name, p))[label]
        if r: print(f"PLANT MISSED {name}: {label}"); bad += 1
        else: red += 1
    print(f"chk29: {n} checks · green {n - sum(1 for nm in CHECKS for l, ok in run(nm, open(f'{d}/.r-{nm}.out').read()) if not ok)} · plants red on their own check {red} of {len(PLANTS)}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
