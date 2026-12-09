#!/usr/bin/env python3
"""chk41.py — Course 10 unit 41's checks over its own captures and README (run by receipts.sh after the captures exist). Each check names the
capture it reads and a regex that one line of it must match (MULTILINE). Then each check's PLANT: the capture text with the matching line(s)
replaced by "PLANTED" - the check must go red on it (a check that cannot fail is reported as BROKEN). usage: chk41.py UNITDIR"""
import re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("build", "core", "exercise", "scan")}; F["README"] = rd("README.md")
C = [
 ("trees", "build", r"^after/ = c10-tiffinbox byte for byte: yes · before/ = \.\./c10-unit40/after byte for byte: yes$"),
 ("diff-one-file", "build", r"^  files: 1 · added lines \(\^\+\[\^\+\]\): \d+ · removed lines \(\^-\[\^-\]\): 0$"),
 ("diff-the-file", "build", r"^    tiffinbox-web/src/test/java/com/tiffinbox/web/SecurityTestToolkitTest\.java: \+\d+ -0 \(new file\)$"),
 ("no-main-line", "build", r"^  main source files changed \(src/main/\): 0 · migrations: before (\d+) after \1$"),
 ("eleven-tests", "build", r"^  TESTS: new test files SecurityTestToolkitTest\.java · @Test lines added 11 · test files changed that existed before 0$"),
 ("scope-0", "build", r"^  SecurityTestToolkitTest\.java lines holding SCOPE_: 0$"),
 ("scope-plant-1", "build", r"^  PLANT .*lines holding SCOPE_: 1$"),
 ("count-after-web", "build", r"-- after/\n  .*tiffinbox-web: default-test \(surefire, not \*IT\) 51 classes / 191 @Test lines · container-tests \(surefire's second execution, \*IT\) 6 classes / 15 @Test lines"),
 ("count-before-web", "build", r"-- before/\n  .*tiffinbox-web: default-test \(surefire, not \*IT\) 50 classes / 180 @Test lines"),
 ("count-client", "build", r"-- after/\n.*\n    tiffinbox-client: default-test \(surefire, not \*IT\) 3 classes / 6 @Test lines"),
 ("count-issuer", "build", r"-- after/\n.*\n.*\n    tiffinbox-issuer: default-test \(surefire, not \*IT\) 1 classes / 2 @Test lines"),
 ("count-plant", "build", r"PLANT=1 on after/.*\n  .*tiffinbox-web: default-test \(surefire, not \*IT\) 52 classes / 192 @Test lines"),
 ("grep-user-5", "build", r"-- after/\n(?:.*\n)*?  +USE \.with\(user\(\.\.\.\)\) +uses +5 "),
 ("grep-csrf-8", "build", r"-- after/\n(?:.*\n)*?  +USE \.with\(csrf\(\.\.\.\)\) +uses +8 "),
 ("grep-jwt-2", "build", r"-- after/\n(?:.*\n)*?  +USE \.with\(jwt\(\.\.\.\)\) +uses +2 "),
 ("grep-oidc-2", "build", r"-- after/\n(?:.*\n)*?  +USE \.with\(oidcLogin\(\.\.\.\)\) +uses +2 "),
 ("grep-mockuser-2", "build", r"-- after/\n(?:.*\n)*?  +@WithMockUser +files +2 "),
 ("grep-springsec-8", "build", r"-- after/\n(?:.*\n)*?  +springSecurity\( +files +8 "),
 ("grep-before-user-1", "build", r"-- before/\n(?:.*\n)*?  +USE \.with\(user\(\.\.\.\)\) +uses +1 "),
 ("grep-plant-user-still-5", "build", r"PLANT=1 on after/ \(@WithMockUser(?:.*\n)*?  +USE \.with\(user\(\.\.\.\)\) +uses +5 "),
 ("grep-plant-jwt-3", "build", r"PLANT=1 on after/ \(@WithMockUser(?:.*\n)*?  +USE \.with\(jwt\(\.\.\.\)\) +uses +3 "),
 ("core-11-green", "core", r"^  report SecurityTestToolkitTest: tests 11 · failures 0 · errors 0 · skipped 0$"),
 ("core-h2-pass", "core", r"^    pass anonymousIsChallengedThroughTheChain$"),
 ("core-c1-pass", "core", r"^    pass signedInLogoutWithoutTheTokenIsRefused$"),
 ("core-w2-pass", "core", r"^    pass mockUserWithOwnerReadsTheList$"),
 ("harness-label", "core", r"^== HARNESS — a test TiffinBox does not ship"),
 ("harness-A-green", "core", r"-- run A(?:.*\n)*?  report Unit41HarnessTest: tests 4 · failures 0 · errors 0"),
 ("harness-A-h1a-pass", "core", r"-- run A(?:.*\n)*?    pass h1Asserting\n"),
 ("harness-h1-200", "core", r"-- run A(?:.*\n)*?  U41ROW H1-anonymous-no-chain 200\n"),
 ("harness-h2-401", "core", r"-- run A(?:.*\n)*?  U41ROW H2-anonymous-with-chain 401 WWW-Authenticate=Basic\n"),
 ("harness-j0", "core", r"-- run A(?:.*\n)*?  U41ROW J0-jwt-default type=JwtAuthenticationToken name=\S+ authorities=\[[^\]]*\]\n"),
 ("harness-B-red", "core", r"-- run B(?:.*\n)*?    RED  h1Asserting :: failure Status expected:<200> but was:<401>"),
 ("harness-B-others-pass", "core", r"-- run B(?:.*\n)*?  report Unit41HarnessTest: tests 4 · failures 1 · errors 0"),
]
for sh in ("bash", "zsh"):
    C += [
     (f"ex-{sh}-broken-fail", "exercise", rf"^{sh} broken: rc 1 · FAIL \( read: \.apply\(springSecurity\(\)\) 0 · 401 asserted 1 .*run: tests 1 · failures 1 · errors 0 · .*expected: 401 but was: 200"),
     (f"ex-{sh}-solution-pass", "exercise", rf"^{sh} solution: rc 0 · PASS \( read: \.apply\(springSecurity\(\)\) 1 · 401 asserted 1 .*run: tests 1 · failures 0 · errors 0"),
     (f"ex-{sh}-wrong200-refused", "exercise", rf"^{sh} wrong-200: rc 1 · FAIL .*run: tests 1 · failures 0 · errors 0.* ; REFUSED BY NAME: the expected status changed to 200: it pins the hole$"),
     (f"ex-{sh}-mockuser-refused", "exercise", rf"^{sh} wrong-mockuser: rc 1 · FAIL .* ; REFUSED BY NAME: @WithMockUser is not the chain: no springSecurity\(\) applied$"),
     (f"ex-{sh}-planted-fail", "exercise", rf"^{sh} planted-broken: rc 1 · FAIL \( read: \.apply\(springSecurity\(\)\) 0 · 401 asserted 1 .*failures 1 .*\)$"),
    ]
C += [
 ("scan-zero", "scan", r"^  README\.md: 40\+ URL-safe run, not letters only 0 · three dot-joined base64url parts, not a dotted name 0 · a secret key=value echo 0 · Basic header value 0 · PEM block 0$"),
 ("scan-clean", "scan", r"files scanned: 4 · CLEAN"),
 ("readme-first-line", "README", r"\A# Course 10 · Unit 41 — Testing Security"),
 ("readme-card", "README", r"^\*\*Exercise card \(23 words, `wc -w`\):\*\* \"This test expects 401 for a stranger asking for TiffinBox's customers, and fails: it got 200\. Fix the test, not the expected status\.\"$"),
 ("readme-forecast-replaced", "README", r"^- \*\*\(3\) every FORECAST replaced"),
]
bad = broken = 0
for name, src, rx in C:
    t = F[src]; r = re.compile(rx, re.M)
    ok = bool(r.search(t))
    planted = r.sub("PLANTED", t, count=1) if ok else t
    pl = not r.search(planted)
    bad += not ok; broken += not pl
    print(f"{'ok ' if ok else 'RED'} {name} ({src}) · plant: {'red' if pl else 'NOT RED - BROKEN'}")
# the card's own word count, by the README's line
m = re.search(r"Exercise card \(23 words, `wc -w`\):\*\* \"([^\"]+)\"", F["README"])
wc = len(m.group(1).split()) if m else -1
print(f"{'ok ' if wc == 23 else 'RED'} card-words: {wc} (plant: the card + one word -> {wc + 1 if m else -1}, {'red' if wc + 1 != 23 else 'NOT RED'})")
notes = re.search(r"^## Notes for the script writer\n(.*?)(?=^## )", F["README"], re.M | re.S)
n = notes.group(1) if notes else ""
dw = len(re.findall(r"\b(seconds?|minutes?|hours?|days?|weeks?|years?)\b", n, re.I))
print(f"{'ok ' if notes and dw == 0 else 'RED'} notes-duration-words: {dw} in {len(n.splitlines())} lines (plant: 'two seconds' appended -> {len(re.findall(r'(seconds?)', n + ' two seconds', re.I)) and 'red'})")
bad += (wc != 23) + (not notes or dw != 0)
print(f"checks {len(C) + 2} · red {bad} · plants not red {broken}")
sys.exit(1 if bad or broken else 0)
