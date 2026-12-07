"""chk30.py — c10-unit30's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk30.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
Every check reads a line the capture printed; no check is wider than its wording. (Twin of c10-unit29/harness/chk29.py.)"""
import re, sys

def has(t, pat): return re.search(pat, t, re.M) is not None

FORBID = r"\{\"status\":403,\"error\":\"Forbidden\",\"path\":\"/revenue\"\}"
INSUF = r"WWW-Authenticate: Bearer error=\"insufficient_scope\", error_description=\"The request requires higher privileges than provided by the access token\.\", error_uri=\"https://tools\.ietf\.org/html/rfc6750#section-3\.1\""
CHECKS = {
  "build": [
    ("after/ builds offline, Downloading 0", r"^build after: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ builds offline, Downloading 0", r"^build before: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the harness tree builds", r"^build harness: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("the edit set is two files, nothing removed", r"^before -> after \(diff -ruN\): files 2 · removed lines \(\^-\[\^-\]\): 0$"),
    ("the files: the anchor README + AuthorityNamesTest", r"^the files: README\.md tiffinbox-web/src/test/java/com/tiffinbox/web/AuthorityNamesTest\.java · added lines"),
    ("main sources unchanged", r"^tiffinbox-\*/src/main in before/ and after/: same \(each module diffed with its test folders excluded\)$"),
    ("the web jar is byte-equal before / after", r"^web jar md5 before/ = after/: yes · "),
    ("the shipped owner line keeps hasAuthority(\"OWNER\")", r"^the owner line in after/ \(TiffinBoxSecurity\.java\): :60 \.requestMatchers\(\"/revenue\", \"/kitchen\", \"/dashboard\"\)\.hasAuthority\(\"OWNER\"\)$"),
    # AuthorityAuthorizationManager holds TWO refusal strings (strings(1) prints each on its own line): the hasAnyRole one is a
    # string-concat recipe, so only its tail survives as a line (the one the unit voices); the hasRole one is whole. Both read in THAT class's block.
    ("read off the jar: AuthorityAuthorizationManager holds the hasAnyRole refusal (the words the unit voices)", r"^  read off the jar \(spring-security-core-7\.1\.3\.jar, org/springframework/security/authorization/AuthorityAuthorizationManager\.class\).*\n(?:    .*\n)*?     is automatically prepended when using hasAnyRole\. Consider using hasAnyAuthority instead\.$"),
    ("read off the jar: AuthorityAuthorizationManager also holds a separate hasRole refusal", r"^  read off the jar \(spring-security-core-7\.1\.3\.jar, org/springframework/security/authorization/AuthorityAuthorizationManager\.class\).*\n(?:    .*\n)*?     should not start with ROLE_ since ROLE_ is automatically prepended when using hasRole\. Consider using hasAuthority instead\.$"),
    ("read off the jar: BearerTokenAccessDeniedHandler holds the insufficient_scope words", r"^    .*The request requires higher privileges than provided by the access token\.$"),
  ],
  "core": [
    ("Ac control: Asha 200 on /revenue", r"^-- Ac control.*\n(?:.*\n){1,3}GET /revenue as Asha -> 200 · \{\"monthRevenue\":24300\}$"),
    ("Ac control: Ravi 403 on /revenue", r"^-- Ac control.*\n(?:.*\n){1,4}GET /revenue as Ravi -> 403 · " + FORBID + "$"),
    ("F the hook: Asha 403 with Boot's body", r"^-- F the hook.*\n(?:.*\n){1,3}GET /revenue as Asha -> 403 · " + FORBID + "$"),
    ("F the hook: Ravi 403", r"^-- F the hook.*\n(?:.*\n){1,4}GET /revenue as Ravi -> 403 · " + FORBID + "$"),
    ("Asha's authorities read on the running app: [FACTOR_PASSWORD, OWNER]", r"^GET /probe/s5a/whoami as Asha -> 200 · principal-type UsernamePasswordAuthenticationToken · name-is-asha true · authorities \[FACTOR_PASSWORD, OWNER\]$"),
    ("Ravi's authorities read on the running app: [CUSTOMER, FACTOR_PASSWORD]", r"^GET /probe/s5a/whoami as Ravi -> 200 · principal-type UsernamePasswordAuthenticationToken · name-is-asha false · authorities \[CUSTOMER, FACTOR_PASSWORD\]$"),
    ("Ac's and F's warnings equal by text", r"^  Ac's and F's WARN / ERROR lines by text: lines (\d+) vs \1 · differing lines 0$"),
    ("29 filters in Ac and F", None),
    ("method level: hasRole('OWNER') refuses Asha", r"^GET /probe/s5a/role as Asha -> 403 · "),
    ("method level: hasAuthority('OWNER') passes Asha", r"^GET /probe/s5a/authority as Asha -> 200 · authority ok$"),
    ("F2: the start stops with Spring Security's words", r"^    java\.lang\.IllegalArgumentException: ROLE_OWNER should not start with ROLE_ since ROLE_ is automatically prepended when using hasAnyRole\. Consider using hasAnyAuthority instead\.$"),
    ("F2 did not start", None),
    ("the issuer's token: 200, three parts, 8 claims, no role claim", r"^  token \(client_credentials, scope orders\.read\): HTTP 200 · shape 3 dot-joined parts · claims 8 .* role / authorities claims present: none$"),
    ("the token's authorities at TiffinBox: [FACTOR_BEARER, SCOPE_orders.read]", r"^GET /probe/s5a/whoami as bearer\(issuer-token\) -> 200 · .*authorities \[FACTOR_BEARER, SCOPE_orders\.read\]$"),
    ("hasAuthority('SCOPE_orders.read') passes the token", r"^GET /probe/s5a/scope as bearer\(issuer-token\) -> 200 · scope ok$"),
    ("bare orders.read refused: insufficient_scope", r"^GET /probe/s5a/scope-bare as bearer\(issuer-token\) -> 403 · " + INSUF),
    ("hasRole('orders.read') refused: insufficient_scope", r"^GET /probe/s5a/scope-role as bearer\(issuer-token\) -> 403 · " + INSUF),
    ("hasRole('OWNER') on the token refused: insufficient_scope", r"^GET /probe/s5a/role as bearer\(issuer-token\) -> 403 · " + INSUF),
    ("hasAuthority('OWNER') on the token refused: insufficient_scope", r"^GET /probe/s5a/authority as bearer\(issuer-token\) -> 403 · " + INSUF),
    ("/revenue with the token refused: insufficient_scope", r"^GET /revenue as bearer\(issuer-token\) -> 403 · " + INSUF),
    ("a Basic Asha on the same JVM keeps OWNER", r"^ the same JVM, HTTP Basic.*\nGET /probe/s5a/whoami as Asha -> 200 · .*authorities \[FACTOR_PASSWORD, OWNER\]$"),
    ("S10.2: B and Aa warnings equal by text", r"^  B vs Aa WARN / ERROR lines by text \(full logger names\): lines (\d+) vs \1 · differing lines 0$"),
    ("S10.2: 29 filters in B and Aa", None),
    ("Spring Security loggers among Aa's warnings: 0 (B: 0)", r"^  of them from a logger under org\.springframework\.security \(full name\): 0 \(B: 0\)$"),
  ],
  "exercise": [
    ("broken FAIL under bash", r"^bash broken: rc 1 · FAIL \( Asha /revenue 403 · Ravi /revenue 403 \)$"),
    ("broken FAIL under zsh -f", r"^zsh broken: rc 1 · FAIL \( Asha /revenue 403 · Ravi /revenue 403 \)$"),
    ("solution PASS under bash", r"^bash solution: rc 0 · PASS \( Asha /revenue 200 · Ravi /revenue 403 \)$"),
    ("solution PASS under zsh -f", r"^zsh solution: rc 0 · PASS \( Asha /revenue 200 · Ravi /revenue 403 \)$"),
    ("refused: the start stops, then named, under bash", r"^bash refused: rc 1 · FAIL \( the start stopped \) ; REFUSED BY NAME: hasRole\(\"ROLE_OWNER\"\) - the start stopped with: java\.lang\.IllegalArgumentException: ROLE_OWNER should not start with ROLE_"),
    ("refused: the start stops, then named, under zsh -f", r"^zsh refused: rc 1 · FAIL \( the start stopped \) ; REFUSED BY NAME: hasRole\(\"ROLE_OWNER\"\) - the start stopped with: java\.lang\.IllegalArgumentException: ROLE_OWNER should not start with ROLE_"),
    ("broken is NOT named as the wrong solution", None),
  ],
}

def chains(t, block_heads):
    n = 0
    for h in block_heads:
        m = re.search(r"^" + re.escape(h) + r".*\n(?:.*\n){0,2}?  chain \[[^]]*\]: 29 filters$", t, re.M)
        n += m is not None
    return n == len(block_heads)

def run(name, t):
    out = []
    for label, pat in CHECKS[name]:
        if label == "29 filters in Ac and F": ok = chains(t, ["-- Ac control", "-- F the hook"])
        elif label == "S10.2: 29 filters in B and Aa":
            ok = len(re.findall(r"^  B up on 21695\n  chain \[[^]]*\]: 29 filters$", t, re.M)) == 1 and len(re.findall(r"^  Aa up on 21696\n  chain \[[^]]*\]: 29 filters$", t, re.M)) == 1
        elif label == "F2 did not start": ok = has(t, r"^  F2 EXITED before its Started line") and not has(t, r"^  F2 STARTED")
        elif label == "broken is NOT named as the wrong solution": ok = not has(t, r"^(bash|zsh) broken: .*REFUSED BY NAME")
        else: ok = has(t, pat)
        out.append((label, ok))
    return out

PLANTS = [(name, label) for name, lst in CHECKS.items() for label, pat in lst]
SPECIAL = {"29 filters in Ac and F": ("filters\n", "filters!\n"),
           "S10.2: 29 filters in B and Aa": ("  B up on 21695\n  chain", "  B up on 21695\n  chain28"),
           "F2 did not start": ("  F2 EXITED before", "  F2 STARTED (not expected)\n  F2 EXITED before"),
           "broken is NOT named as the wrong solution": ("\nbash broken: rc 1 · FAIL", "\nbash broken: rc 1 · REFUSED BY NAME FAIL")}

def plant(name, label, t):
    if label in SPECIAL:
        a, b = SPECIAL[label]
        return t.replace(a, b) if label == "29 filters in Ac and F" else t.replace(a, b, 1)
    pat = dict(CHECKS[name])[label]
    def f(m):
        s = m.group(0); i = len(s) - 1
        while i > 0 and not s[i].isalnum(): i -= 1   # change the last letter or digit of the match (every match)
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
    green = n - sum(1 for nm in CHECKS for l, ok in run(nm, open(f'{d}/.r-{nm}.out').read()) if not ok)
    print(f"chk30: {n} checks · green {green} · plants red on their own check {red} of {len(PLANTS)}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
