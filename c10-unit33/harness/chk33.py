"""chk33.py — c10-unit33's checks over its own captures; each check has a plant (one substitution in the capture) that must turn it red.
usage: chk33.py DIR          run every check over DIR/.r-<name>.out, then every plant (each must be red on its own check); exit 1 on any miss
A core check is a pattern that must be found exactly ONCE in each of the r1, r2, r3 blocks of its row set (the "-- J rN" / "-- S rN" /
"-- X rN" / "-- W rN" heads) — so every core fact is ×3 by construction; its plant changes the FIRST match only (r1), so a check that
counted fewer than three runs could not stay green. No check is wider than its wording. (Twin of c10-unit32/harness/chk32.py; scan has its
own check.)"""
import re, sys

FIRST = r"first line: day,customer,meals,price per meal,amount>"
def f403(p): return r"403 · \{\"status\":403,\"error\":\"Forbidden\",\"path\":\"" + re.escape(p) + r"\"\}"
def g(path, who): return r"^GET " + re.escape(path) + " as " + who + " -> "
ACL3 = r"\n   counted: statements 3 \| 1x select acl_class\+acl_entry\+acl_object_identity\+acl_sid \| 1x select app_user \| 1x select customer$"
TWO = r"\n   counted: statements 2 \| 1x select app_user \| 1x select customer$"
A = "/probe/s5b/acl/"
BILL = "/api/v1/customers/"
DENY = r"WARN org\.springframework\.security\.access\.expression\.DenyAllPermissionEvaluator : Denying user Ravi permission 'READ' on object com\.tiffinbox\.CustomerEntity$"
CHECKS = {
  "build": [
    ("th (the harness tree) builds offline, Downloading 0", None, r"^build th: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("after/ builds offline, Downloading 0", None, r"^build ta: exit 0 · Downloading 0 · BUILD SUCCESS$"),
    ("before/ and after/ are c10-unit32/after; c10-tiffinbox is that tree (75856583)", None,
     r"^the unit's trees: before/ -> \.\./c10-unit32/after · after/ -> \.\./c10-unit32/after · HEAD:c10-tiffinbox 758565833977 · HEAD:c10-unit32/after 758565833977$"),
    ("the harness adds five files and changes two (pom, TiffinBoxSecurity)", None,
     r"^files the harness adds to th's web source: BlueShare\.java Ev32Sql\.java Ev33Wrong\.java ProbeS5B\.java V900__probe_acl\.sql · files it changes: 2$"),
    ("four ACL tables", None, r"^the ACL tables in harness/V900__probe_acl\.sql: 4 \(acl_sid acl_class acl_object_identity acl_entry\)$"),
    ("the wiring: 7 beans in the Acl class + 1 declared handler", None, r"^the harness's ACL wiring, .*: lines \d+ · @Bean methods in it 7 · the declared expression handler outside it: 1$"),
    ("the labelled route asks hasPermission(#customer, 'READ')", None, r"^the labelled harness route and its check: :\d+ +@PreAuthorize\(\"hasPermission\(#customer, 'READ'\)\"\) \| :\d+ +@GetMapping\(value = \"/probe/s5b/acl/\{name\}\""),
    ("the harness jar adds one library: the ACL module 7.1.3", None, r"^web jar BOOT-INF/lib entries ta (\d+) th \d+ · in th only: spring-security-acl-7\.1\.3\.jar · in ta only: 0$"),
    ("DenyAllPermissionEvaluator's words read off the jar", None, r"^DenyAllPermissionEvaluator's WARN text, read off the jar .*: Denying user %s permission '%s' on object %s$"),
  ],
  "core": [
    ("J1: the seed wrote 5 / 1 / 4 / 5 rows", "J", r"^ J1 .*\n.*\n.*\n  PROBE-S5B acl rows: acl_sid 5 · acl_class 1 · acl_object_identity 4 · acl_entry 5$"),
    ("J1: 29 filters, 0 Spring Security WARN lines", "J", r"^  chain \[any request\]: 29 filters\n  WARN/ERROR lines under org\.springframework\.security: 0$"),
    ("J1 hook: Ravi -> Meera on the ACL route 200, 3 statements the first time (one join over the four tables)", "J", r"the first check of each record after that, then again:\n" + g(A + "Meera", "Ravi") + r"200 · acl-bill Meera" + ACL3),
    ("J1: the same check again 2 statements (no ACL statement)", "J", r"acl_sid \| 1x select app_user \| 1x select customer\n" + g(A + "Meera", "Ravi") + r"200 · acl-bill Meera" + TWO + "\n" + g(A + "Sunil", "Ravi")),
    ("J1: Ravi -> Sunil 403", "J", g(A + "Sunil", "Ravi") + f403(A + "Sunil") + ACL3),
    ("J1: Ravi -> his own 200", "J", r"^ J1 (?:(?! J2 = ).*\n)+?" + g(A + "Ravi", "Ravi") + r"200 · acl-bill Ravi" + ACL3),
    ("J1: Meera -> her own 200", "J", g(A + "Meera", "Meera") + r"200 · acl-bill Meera" + TWO),
    ("J1: Asha (owner) -> Meera 403: no entry names her", "J", g(A + "Meera", "Asha") + f403(A + "Meera") + TWO + "\n" + g(A + "Nobody", "Ravi")),
    ("J1 hook: the real bill route, same JVM, same entry: Ravi -> Meera 403, 1 statement", "J",
     r"TiffinBox's real bill route, the same JVM, the same entry in the tables:\n" + g(BILL + "Meera/bill", "Ravi") + f403(BILL + "Meera/bill") + r"\n   counted: statements 1 \| 1x select app_user$"),
    ("J2: the shared entry gone: 4 entries", "J", r"^  PROBE-S5B acl rows: acl_sid 5 · acl_class 1 · acl_object_identity 4 · acl_entry 4$"),
    ("J2 control: Ravi -> Meera 403", "J", r"^ the ACL cache emptied: 200\n" + g(A + "Meera", "Ravi") + f403(A + "Meera") + ACL3),
    ("J3: no ACL beans: Ravi -> his own 403, DenyAllPermissionEvaluator's WARN", "J", r"^ J3 (?:.*\n)+?" + g(A + "Ravi", "Ravi") + f403(A + "Ravi") + TWO + r"(?:\n.*)+?\n    " + DENY),
    ("S1: the shares table holds one row", "S", r"^ S1 (?:.*\n){3}  BLUE-S5B share table: 1 row\(s\)$"),
    ("S1: the ACL route beside it, 3 then 2", "S", r"^ the ACL cache emptied: 200\n" + g(A + "Meera", "Ravi") + r"200 · acl-bill Meera" + ACL3 + "\n" + g(A + "Meera", "Ravi") + r"200 · acl-bill Meera" + TWO),
    ("S1: the real bill route with the share row: Ravi -> Meera 200 (CSV), 3 statements then 2", "S",
     r"the shares rule:\n" + g(BILL + "Meera/bill", "Ravi") + r"200 · <626 bytes; " + FIRST + r"\n   counted: statements 3 \| 1x select app_user \| 1x select customer \| 1x select customer_share\n" +
     g(BILL + "Meera/bill", "Ravi") + r"200 · <626 bytes; " + FIRST + r"\n   counted: statements 2 \| 1x select app_user \| 1x select customer_share$"),
    ("S1: Ravi -> Sunil 403, 2 statements", "S", g(BILL + "Sunil/bill", "Ravi") + f403(BILL + "Sunil/bill") + r"\n   counted: statements 2 \| 1x select app_user \| 1x select customer_share$"),
    ("S1: Asha 200, 1 statement", "S", g(BILL + "Meera/bill", "Asha") + r"200 · <626 bytes; " + FIRST + r"\n   counted: statements 1 \| 1x select app_user$"),
    ("S2 control: the row absent: Ravi -> Meera 403, 2 statements", "S", r"share table: 0 row\(s\)\n" + g(BILL + "Meera/bill", "Ravi") + f403(BILL + "Meera/bill") + r"\n   counted: statements 2 \| 1x select app_user \| 1x select customer_share$"),
    ("S0: the shipped rule, same jar: 403, 1 statement", "S", r"^ S0 (?:.*\n){3}" + g(BILL + "Meera/bill", "Ravi") + f403(BILL + "Meera/bill") + r"\n   counted: statements 1 \| 1x select app_user$"),
    ("X1: no cache: the start stops, AclCache required", "X", r"^  X1 EXITED before its Started line(?:.*\n)+?   deepest Caused by: Caused by: java\.lang\.IllegalArgumentException: AclCache required$"),
    ("X2: the module's own identity query on H2: the seed's first ACL write fails, call identity()", "X",
     r"^  X2 EXITED after its Started line .*\n   deepest Caused by: Caused by: org\.h2\.jdbc\.JdbcSQLSyntaxErrorException: Function \"IDENTITY\" not found; SQL statement:\n   after 'Application run failed': org\.springframework\.jdbc\.BadSqlGrammarException: StatementCallback; bad SQL grammar \[call identity\(\)\]$"),
    ("X3: no transaction: Transaction must be running", "X", r"^  X3 EXITED after its Started line .*\n.*\n   after 'Application run failed': java\.lang\.IllegalArgumentException: Transaction must be running$"),
    ("X4: no tables: H2's Table ACL_SID not found", "X", r"^  X4 EXITED after its Started line .*\n   deepest Caused by: Caused by: org\.h2\.jdbc\.JdbcSQLSyntaxErrorException: Table \"ACL_SID\" not found; SQL statement:$"),
    ("X5: the evaluator as a bean only: Ravi -> his own 403 + DenyAll WARN", "X", g(A + "Ravi", "Ravi") + f403(A + "Ravi") + r"\n   DenyAllPermissionEvaluator lines in X5's log: 1\n    " + DENY),
    ("W0: Ravi holds CUSTOMER; his own record 403", "W", r"^ W0 (?:.*\n){3}" + g("/probe/s5b/whoami", "Ravi") + r"200 · Ravi \[CUSTOMER, FACTOR_PASSWORD\]\n" + g(A + "Ravi", "Ravi") + f403(A + "Ravi") + "$"),
    ("W1: the wrong solution: Ravi re-stored as OWNER (1 row)", "W", r"^ W1 (?:.*\n){3}  EV33 wrong solution: app_user rows re-stored as OWNER: 1$"),
    ("W1: Ravi is OWNER now and his own record is still 403 (DenyAll WARN)", "W", r"^ W1 (?:.*\n){4}" + g("/probe/s5b/whoami", "Ravi") + r"200 · Ravi \[FACTOR_PASSWORD, OWNER\]\n" + g(A + "Ravi", "Ravi") + f403(A + "Ravi") + r"\n(?:.*\n)+?    " + DENY),
    ("W1: as OWNER, Ravi passes the owner line (/revenue 200) — the authority took effect", "W", g("/revenue", "Ravi") + r"200 · \{\"monthRevenue\":\d+\}$"),
    ("W2 control: the handler declared: Ravi -> his own 200, Sunil's 403 (still OWNER)", "W", r"^ W2 (?:.*\n){4}" + g(A + "Ravi", "Ravi") + r"200 · acl-bill Ravi\n" + g(A + "Sunil", "Ravi") + f403(A + "Sunil") + "$"),
    ("S10.2: 29 filters on after/ and on th's default start", None, None),
    ("S10.2: the chain line byte-equal", None, r"^  chain line byte-equal A0 / H0: yes$"),
    ("S10.2: WARN lines equal by text, none from Spring Security", None, r"^  A0 vs H0 WARN / ERROR lines by text \(full logger names\): lines (\d+) vs \1 · differing lines 0\n  of them from a logger under org\.springframework\.security \(full name\): 0 \(A0: 0\)$"),
    ("S10.2: th's default start answers Ravi -> Meera's bill 403 as the anchor", None, r"^  A0 up on 21728\n(?:.*\n)" + g(BILL + "Meera/bill", "Ravi") + f403(BILL + "Meera/bill") + r"\n(?:.*\n)*?  H0 up on 21728\n(?:.*\n)" + g(BILL + "Meera/bill", "Ravi") + f403(BILL + "Meera/bill") + "$"),
  ],
  "exercise": [
    ("broken FAIL under bash (Ravi refused his own record)", None, r"^bash broken: rc 1 · FAIL \( Ravi -> Ravi 403, other body · Ravi -> Sunil 403 · Meera -> Meera 403, other body \)$"),
    ("broken FAIL under zsh -f", None, r"^zsh broken: rc 1 · FAIL \( Ravi -> Ravi 403, other body · Ravi -> Sunil 403 · Meera -> Meera 403, other body \)$"),
    ("solution PASS under bash", None, r"^bash solution: rc 0 · PASS \( Ravi -> Ravi 200, 'acl-bill Ravi' · Ravi -> Sunil 403 · Meera -> Meera 200, 'acl-bill Meera' \)$"),
    ("solution PASS under zsh -f", None, r"^zsh solution: rc 0 · PASS \( Ravi -> Ravi 200, 'acl-bill Ravi' · Ravi -> Sunil 403 · Meera -> Meera 200, 'acl-bill Meera' \)$"),
    ("refused: fails by behaviour (Ravi 403), then named, under bash", None, r"^bash refused: rc 1 · FAIL \( Ravi -> Ravi 403, other body · Ravi -> Sunil 403 · Meera -> Meera 403, other body \) ; REFUSED BY NAME: Ravi given the OWNER authority \(make him admin\) - Ravi's own record: 403$"),
    ("refused: fails by behaviour (Ravi 403), then named, under zsh -f", None, r"^zsh refused: rc 1 · FAIL \( Ravi -> Ravi 403, other body · Ravi -> Sunil 403 · Meera -> Meera 403, other body \) ; REFUSED BY NAME: Ravi given the OWNER authority \(make him admin\) - Ravi's own record: 403$"),
    ("broken is NOT named as the wrong solution", None, None),
  ],
  "scan": [
    ("every scan count reads 0 for the four files", None, None),
  ],
}

def blocks(t, kind):
    return [m.group(0) for m in re.finditer(r"^-- " + kind + r" r[123]\n(?:(?!-- ).*\n?)*", t, re.M)]

def ok_core(t, kind, pat):
    bs = blocks(t, kind)
    return len(bs) == 3 and all(len(re.findall(pat, b, re.M)) == 1 for b in bs)

def run(name, t):
    out = []
    for label, kind, pat in CHECKS[name]:
        if label == "S10.2: 29 filters on after/ and on th's default start":
            ok = len(re.findall(r"^  A0 up on 21728\n  chain \[any request\]: 29 filters$", t, re.M)) == 1 and len(re.findall(r"^  H0 up on 21728\n  chain \[any request\]: 29 filters$", t, re.M)) == 1
        elif label == "broken is NOT named as the wrong solution":
            ok = re.search(r"^(bash|zsh) broken: ", t, re.M) is not None and re.search(r"^(bash|zsh) broken: .*REFUSED BY NAME", t, re.M) is None
        elif label == "every scan count reads 0 for the four files":
            rows = re.findall(r"^  (\.r-build\.out|\.r-core\.out|\.r-exercise\.out|README\.md): (.*)$", t, re.M)
            ok = len(rows) == 4 and all(set(re.findall(r" (\d+)(?: ·|$)", r[1])) == {"0"} for r in rows)
        elif kind:
            ok = ok_core(t, kind, pat)
        else:
            ok = re.search(pat, t, re.M) is not None
        out.append((label, ok))
    return out

SPECIAL = {"S10.2: 29 filters on after/ and on th's default start": ("  H0 up on 21728\n  chain [any request]: 29", "  H0 up on 21728\n  chain [any request]: 28"),
           "broken is NOT named as the wrong solution": ("\nbash broken: rc 1 · FAIL", "\nbash broken: rc 1 · REFUSED BY NAME FAIL"),
           "every scan count reads 0 for the four files": ("  README.md: 40+ URL-safe run 0", "  README.md: 40+ URL-safe run 1")}

def plant(name, label, t):
    if label in SPECIAL:
        a, b = SPECIAL[label]; return t.replace(a, b, 1)
    pat = [p for l, k, p in CHECKS[name] if l == label][0]
    def f(m):
        s = m.group(0); i = len(s) - 1
        while i > 0 and not s[i].isalpha(): i -= 1   # change the last LETTER of the FIRST match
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
    print(f"chk33: {n} checks · green {green} · plants red on their own check {red} of {plants}")
    return 1 if bad else 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
