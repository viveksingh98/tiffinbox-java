#!/usr/bin/env python3
"""chk43.py — Course 10 unit 43's checks over its own captures and README (run by receipts.sh after the captures exist). Each check names the
capture it reads and a regex that one line (or block) of it must match (MULTILINE). Then each check's PLANT: the capture text with the first
match replaced by "PLANTED" - the check must go red on it (a check that cannot fail is reported as BROKEN). Two count checks (19 CHECK rows
PASS / 13 PLANT rows FAIL) are planted by flipping one row's verdict. usage: chk43.py UNITDIR"""
import re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("build", "core", "exercise", "scan")}; F["README"] = rd("README.md")
C = [
 ("trees", "build", r"^after/ = c10-tiffinbox byte for byte: yes · before/ = \.\./c10-unit41/after byte for byte: yes$"),
 ("no-probe-file", "build", r"^Probe\* files under after/ and \.\./c10-tiffinbox \(find\): 0$"),
 ("diff-four-files", "build", r"^  files: 4 · added lines \(\^\+\[\^\+\]\): 17 · removed lines \(\^-\[\^-\]\): 2$"),
 ("diff-security-line", "build", r"^    tiffinbox-web/src/main/java/com/tiffinbox/web/TiffinBoxSecurity\.java: \+1 -1$"),
 ("diff-opaque-line", "build", r"^    tiffinbox-web/src/test/java/com/tiffinbox/web/ResourceServerOpaqueTest\.java: \+1 -1$"),
 ("diff-toolkit", "build", r"^    tiffinbox-web/src/test/java/com/tiffinbox/web/SecurityTestToolkitTest\.java: \+8 -0$"),
 ("diff-readme", "build", r"^    README\.md: \+7 -0$"),
 ("no-migration-no-new-file", "build", r"^  migrations: before (\d+) after \1 · new files: 0$"),
 ("closure-test-only-after", "build", r"^  the closure test in after/: 1 · in before/: 0$"),
 ("plant-ln43-one-line", "build", r"^  ln43: 1 changed lines · < @Component"),
 ("plant-tp1-two-lines", "build", r"^  tp1: 2 changed lines · "),
 ("count-after-web", "build", r"-- after/\n  .*tiffinbox-web: default-test \(surefire, not \*IT\) 51 classes / 192 @Test lines · container-tests \(surefire's second execution, \*IT\) 6 classes / 15 @Test lines"),
 ("count-before-web", "build", r"-- before/\n  .*tiffinbox-web: default-test \(surefire, not \*IT\) 51 classes / 191 @Test lines"),
 ("count-plant", "build", r"PLANT=1 on after/.*\n  .*tiffinbox-web: default-test \(surefire, not \*IT\) 52 classes / 193 @Test lines"),
 ("packages-built", "build", r"^  tn: exit 0 · Downloading 0 · BUILD SUCCESS\n  before: exit 0 · Downloading 0 · BUILD SUCCESS\n  ln43: exit 0 · Downloading 0 · BUILD SUCCESS\n  ph43: exit 0 · Downloading 0 · BUILD SUCCESS$"),
 ("start-chain-33", "core", r"^  chain \[any request\]: 33 filters$"),
 ("start-profiles", "core", r"^  active profiles: \"oauth2\", \"resource-server\"$"),
 ("start-h2", "core", r"^  datasource the start used: jdbc:h2:mem · PostgreSQL / Redis started by this receipt: none$"),
 ("F1", "core", r"^CHECK F1 after: asha's walk, GET /dashboard · want: 200 · got: 200 -> PASS$"),
 ("F1z", "core", r"^CHECK F1z after: zoe's walk .* · want: 403 · got: 403 -> PASS$"),
 ("F1-plant", "core", r"^CHECK PLANT F1 ln43 \(LABELLED copy, no account link\).* · want: 200 · got: 403 -> FAIL$"),
 ("F2", "core", r"^CHECK F2 after: the machine token GET /api/v1/orders \(status·items\) · want: 200·5 · got: 200·5 -> PASS$"),
 ("F2-plant", "core", r"^CHECK PLANT F2 after: .* · got: 401 \(Bearer error=\"invalid_token\"\) -> FAIL$"),
 ("F3-zoe-after", "core", r"^CHECK F3 after: zoe \(her Keycloak session\) GET /api/v1/customers · want: 403·no JSON · got: 403·no JSON -> PASS$"),
 ("F3-asha-session", "core", r"^CHECK F3 after: Asha \(her Keycloak session\) GET /api/v1/customers · want: 200·4 · got: 200·4 -> PASS$"),
 ("F3-ravi-own", "core", r"^CHECK F3 after: Ravi \(Basic\) GET /api/v1/customers/Ravi \(his own record\) · want: 200 · got: 200 -> PASS$"),
 ("F3-accept-pair", "core", r"^CHECK F3 after: anonymous GET /api/v1/customers, Accept application/json · want: 401 · got: 401 -> PASS\nCHECK F3 after: the same, Accept text/html \(one header changed\) · want: 302 · got: 302 -> PASS$"),
 ("HOOK", "core", r"^  HOOK before: zoe \(her Keycloak session\) GET /api/v1/customers -> 200·4$"),
 ("F3-plant-before-4", "core", r"(?:^CHECK PLANT F3 before \(TiffinBox as shipped, must FAIL\): .* · got: 200·4 -> FAIL\n){4}"),
 ("F4", "core", r"^CHECK F4 after: the keyed write WITHOUT the CSRF token.* · want: 403 · got: 403 -> PASS$"),
 ("F4-plant-201", "core", r"^CHECK PLANT F4 after: the same write WITH the CSRF token .* · got: 201 -> FAIL$"),
 ("F5", "core", r"^CHECK F5 after: GET /login · want: (csp=frame-ancestors 'none'\|ref=same-origin\|xfo=DENY) · got: \1 -> PASS$"),
 ("F5-plant", "core", r"^CHECK PLANT F5 ph43 \(LABELLED copy, no headers customizer\).* · got: csp=\|ref=\|xfo=DENY -> FAIL$"),
 ("F6", "core", r"^CHECK F6 after: MethodSecurityTest report · want: Tests run: 3, Failures: 0 · got: Tests run: 3, Failures: 0 -> PASS$"),
 ("F6-plant", "core", r"^CHECK PLANT F6 pms .* · got: Tests run: 3, Failures: 1 -> FAIL$"),
 ("F7", "core", r"^CHECK F7 after: the client's orderPage WITH the token · want: 200 · items 5 · got: 200 · items 5 -> PASS$"),
 ("F7-plant", "core", r"^CHECK PLANT F7 after: the same call WITHOUT the token .* · got: 401 \(Unauthorized\) -> FAIL$"),
 ("F8", "core", r"^CHECK F8 after: SecurityTestToolkitTest report · want: Tests run: 12, Failures: 0 · got: Tests run: 12, Failures: 0 -> PASS$"),
 ("F8-p41-red-line", "core", r"^    red: SecurityTestToolkitTest\.anonymousIsChallengedThroughTheChain:\d+ .*\nCHECK PLANT F8 p41 .* · got: Tests run: 12, Failures: 1 -> FAIL$"),
 ("F8-tp1-red-line", "core", r"^    red: SecurityTestToolkitTest\.signedInNonOwnerIsRefusedTheApiListAndTheOwnerReadsIt:\d+ \[L1 GET /api/v1/customers as user\(ravi\)\].*\nCHECK PLANT F8 tp1 .* · got: Tests run: 12, Failures: 1 -> FAIL$"),
 ("F8h", "core", r"^CHECK F8h after: SecurityHeadersTest report · want: Tests run: 2, Failures: 0 · got: Tests run: 2, Failures: 0 -> PASS$"),
 ("F8h-plant", "core", r"^CHECK PLANT F8h ph43 .* · got: Tests run: 2, Failures: 2 -> FAIL$"),
 ("docker-equal", "core", r"^after: containers c10u43-\*: 0 · images \d+ volumes \d+ running \d+ · equal to before: yes · listeners 21825/21840/21820: 0/0/0$"),
 ("r43-exit", "core", r"^r43 exit 0$"),
]
for sh in ("bash", "zsh"):
    C += [
     (f"ex-{sh}-broken-fail", "exercise", rf"^{sh} broken: rc 1 · FAIL \( read: anyRequest\(\)\.hasAuthority\(OWNER\) 0 · /api/v1/\*\* owner line 0 ; run: 3 PASS 3 FAIL ; failed: Ravi .*got 200·4;Kiran .*got 200·4;machine token GET /api/v1/customers got 200·4 \)$"),
     (f"ex-{sh}-solution-pass", "exercise", rf"^{sh} solution: rc 0 · PASS \( read: anyRequest\(\)\.hasAuthority\(OWNER\) 0 · /api/v1/\*\* owner line 0 ; run: 6 PASS 0 FAIL \)$"),
     (f"ex-{sh}-w1-refused", "exercise", rf"^{sh} wrong-anyrequest-owner: rc 1 · FAIL \( read: anyRequest\(\)\.hasAuthority\(OWNER\) 1 .*; run: 5 PASS 1 FAIL ; failed: machine token GET /api/v1/orders got 403 \) ; REFUSED BY NAME: W1 "),
     (f"ex-{sh}-w2-refused", "exercise", rf"^{sh} wrong-api-wildcard: rc 1 · FAIL \( read: .*/api/v1/\*\* owner line 1 ; run: 4 PASS 2 FAIL ; failed: machine token GET /api/v1/orders got 403;Ravi \(Basic\) GET /api/v1/customers/Ravi \(his own record\) got 403 \) ; REFUSED BY NAME: W2 "),
     (f"ex-{sh}-nearmiss-fail", "exercise", rf"^{sh} planted-broken: rc 1 · FAIL \( .*run: 3 PASS 3 FAIL ; failed: Ravi "),
    ]
C += [
 ("scan-clean", "scan", r"^files scanned: \d+ · CLEAN "),
 ("scan-allow-used-readme", "scan", r"^allow-lines used in README\.md: .*H2-seven-responses-md5 \d+"),
 ("scan-plant6-bare-hex", "scan", r"^plant6 -> exit 1 · HIT .*32-hex not allow-listed 1"),
 ("scan-plant8-md5-word", "scan", r"^plant8 -> exit 1 · HIT "),
 ("scan-plant4-no-newline", "scan", r"^plant4 -> exit 1 · HIT .*values 1"),
 ("scan-control-clean", "scan", r"^plant0 -> exit 0 · files scanned: 1 · CLEAN"),
 ("readme-first-line", "README", r"\A# Course 10 · Unit 43 — Capstone: TiffinBox, Locked Down"),
 ("readme-card", "README", r"^\*\*Exercise card \(20 words, `wc -w`\):\*\* \"Ravi, Kiran and the machine token can read every customer\. Close GET /api/v1/customers to the owner, and close nothing else\.\"$"),
 ("readme-open-rows", "README", r"C10-14.*C10-16e.*C10-23"),
]
bad = broken = 0
for name, src, rx in C:
    t = F[src]; r = re.compile(rx, re.M)
    ok = bool(r.search(t))
    planted = r.sub("PLANTED", t, count=1) if ok else t
    pl = not r.search(planted)
    bad += not ok; broken += not pl
    print(f"{'ok ' if ok else 'RED'} {name} ({src}) · plant: {'red' if pl else 'NOT RED - BROKEN'}")
def counts(t):
    rows = re.findall(r"^CHECK (?!PLANT )(.*) -> (PASS|FAIL)$", t, re.M); pl = re.findall(r"^CHECK PLANT (.*) -> (PASS|FAIL)$", t, re.M)
    return (sum(v == "PASS" for _, v in rows), len(rows), sum(v == "FAIL" for _, v in pl), len(pl))
c = counts(F["core"]); okc = c == (19, 19, 13, 13)
flip = re.sub(r"^(CHECK F2 after: .*) -> PASS$", r"\1 -> FAIL", F["core"], count=1, flags=re.M); plc = counts(flip) != (19, 19, 13, 13)
print(f"{'ok ' if okc else 'RED'} check-rows: {c[0]}/{c[1]} rows PASS · {c[2]}/{c[3]} plant rows FAIL (want 19/19 · 13/13) · plant: one row flipped to FAIL -> {'red' if plc else 'NOT RED - BROKEN'}")
bad += not okc; broken += not plc
m = re.search(r"Exercise card \(20 words, `wc -w`\):\*\* \"([^\"]+)\"", F["README"])
wc = len(m.group(1).split()) if m else -1
print(f"{'ok ' if wc == 20 else 'RED'} card-words: {wc} (<= 25; plant: the card + six words -> {wc + 6}, {'red' if wc + 6 > 25 else 'NOT RED'})")
notes = re.search(r"^## Notes for the script writer\n(.*?)(?=^## )", F["README"], re.M | re.S)
n = notes.group(1) if notes else ""
dwr = r"\b(seconds?|minutes?|hours?|weeks?|years?|days?)\b(?!=)"
dw = len(re.findall(dwr, n, re.I))
print(f"{'ok ' if notes and dw == 0 else 'RED'} notes-duration-words: {dw} in {len(n.splitlines())} lines (plant: 'two seconds' appended -> {'red' if re.findall(dwr, n + ' two seconds', re.I) else 'NOT RED'})")
bad += (wc != 20) + (not notes or dw != 0)
print(f"checks {len(C) + 3} · red {bad} · plants not red {broken}")
sys.exit(1 if bad or broken else 0)
