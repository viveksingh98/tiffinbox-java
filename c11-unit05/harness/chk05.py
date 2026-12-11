#!/usr/bin/env python3
"""chk05.py — Course 11 unit 05's checks over its own captures and README (run by receipts.sh after the captures exist; unit 03's chk03.py
shape). Each check names the capture (or capture block) it reads and a regex (MULTILINE) that must match. Then each check's PLANT: the text
with the check's first match replaced by "PLANTED" - the check must go red on it (a check that cannot fail is reported BROKEN). Checks that
DISTINGUISH carry a WRONG-FIGURE plant: (pattern, replacement) applied to the text - the wrong answer's shape (another layer count, another
hook number) - which must also turn the check red. The verify checks run only when .r-verify.out exists and VERIFY is not 0; otherwise ONE
check asserts the README says L2 is NOT MEASURED. usage: chk05.py UNITDIR"""
import os, re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("tree", "core", "verify", "exercise", "stale", "scan")}; F["README"] = rd("README.md")
VER = os.environ.get("VERIFY", "1") == "1" and os.path.exists(f"{u}/.r-verify.out")
core = F["core"]
def cut(t, a, b):
    i = t.find(a); j = t.find(b, i + 1) if i >= 0 else -1
    return t[i:j] if i >= 0 and j > i else ""
F["L1"] = cut(core, "== L1", "== S11.21"); F["bean"] = cut(core, "== S11.21", "== L3"); F["L3"] = cut(core, "== L3", "== L4"); F["L4"] = cut(core, "== L4", "\ncore05 exit")
WD = sum(1 for _ in rd("exercise/SOLUTION.txt").replace("SOLUTION: ", "", 1).split())
WQ = sum(1 for _ in rd("exercise/QUESTION.txt").replace("QUESTION: ", "", 1).split())
F["words"] = f"solution sentence words: {WD} · question words: {WQ}"
G = r"(?:\d+ / \d+)"
C = [  # name, capture, regex, wrong-figure plant (pattern, replacement) or None
 ("tree-no-change", "tree", r"^\.\./c11-tiffinbox = \.\./c11-unit04/after byte for byte \(target/ excluded\): yes$", ("yes$", "no")),
 ("tree-ids-equal", "tree", r"^git tree ids at HEAD: HEAD:c11-tiffinbox (da8f0b15[0-9a-f]{32}) · HEAD:c11-unit04/after \1$", ("HEAD:c11-unit04/after da8f0b15", "HEAD:c11-unit04/after 13cf27c9")),
 ("tree-no-harness", "tree", r"^harness files under \.\./c11-tiffinbox and \.\./c11-unit04/after \([^)]*\): 0$", None),
 ("core-maven-offline", "L1", r"^  mvn -o clean package \(the whole reactor\): maven exit 0 · Downloading from: 0$", ("Downloading from: 0", "Downloading from: 3")),
 ("core-web-192", "L1", r"^    tiffinbox-web: Tests run: 192, Failures: 0, Errors: 0, Skipped: 0 · TEST-\*\.xml reports: 51$", ("Tests run: 192", "Tests run: 193")),
 ("layer-definition-printed", "L1", r"^  layer definition \(one for every row\): .*Never read off the class's name\.$", None),
 ("layer-no-context", "L1", r"^  +LAYER no context: 1 / 3 · contexts 0 ", ("LAYER no context: 1 / 3", "LAYER no context: 2 / 5")),
 ("layer-minimal", "L1", r"^  +LAYER minimal context: 3 / 3 · contexts 3 · beans 14 · TiffinBox's 1 · web server none$", ("minimal context: 3 / 3", "minimal context: 3 / 4")),
 ("layer-slice", "L1", r"^  +LAYER slice: 1 / 15 · contexts 1 · beans 250 · TiffinBox's 21 · web server none · .*WebMvcTest$", ("beans 250", "beans 702")),
 ("layer-full-mock", "L1", r"^  +LAYER full MOCK: 22 / 90 · contexts \d+ · beans 702\b[^·]*· TiffinBox's 50 · web server none$", ("full MOCK: 22 / 90", "full MOCK: 23 / 93")),
 ("layer-full-random-port", "L1", r"^  +LAYER full RANDOM_PORT: 24 / 81 · contexts \d+ · beans 707\b[^·]*· TiffinBox's [^·]+· web server TomcatWebServer$", ("web server TomcatWebServer", "web server none")),
 ("layer-sum-equals-reports", "L1", r"^  +SUM of the layers: 51 classes / 192 tests · the reports' totals 51 / 192 · EQUAL$", ("EQUAL$", "DIFFER")),
 ("hook-171-of-192", "L1", r"^  +DERIVED tests that start the whole application \(full MOCK \+ full RANDOM_PORT\): 171 of 192$", ("171 of 192", "172 of 192")),
 ("hook-3-start-none", "L1", r"^  +DERIVED tests that start no context: 3 of 192$", ("3 of 192", "4 of 192")),
 ("contexts-15", "L1", r"^  +DERIVED contexts the census numbered in this run: 15$\n(?:.*\n)*?  -- the witness's lines \(ContextCacheReport, the tree's own\): \d+ · last: context cache: 15 contexts loaded in this test JVM, 15 held, ", ("15 contexts loaded", "14 contexts loaded")),
 ("layers-no-stop", "L1", r"^  layers05 exit 0$", None),
 ("layer-each-class-one-row", "L1", r"\A(?![\s\S]*^  STOP )", None),
 ("plant-drop-moves", "L1", r"^  PLANT drop \(one census class line dropped in memory\): exit 0 · LAYER no context: (?!1 / 3)\d+ / \d+\|DERIVED tests that start the whole application \(full MOCK \+ full RANDOM_PORT\): (?!171 )\d+ of 192\|DERIVED tests that start no context: (?!3 )\d+ of 192$", ("start no context: 5 of 192", "start no context: 3 of 192")),
 ("plant-dup-stops", "L1", r"^  PLANT dup \(one class given a second context of another layer\): exit 2 · STOP lines 1$", ("exit 2 · STOP lines 1", "exit 0 · STOP lines 0")),
 ("locale-en-us", "L1", r"^  -- the census's own fork line: locale en_US · forks with a census: 1 · the POM's argLine tokens in the fork's JVM arguments: 1$", ("locale en_US", "locale de_DE")),
 ("bean-check-pass", "bean", r"\A(?=[\s\S]*FeedTest · \(707, 50\) · \(707, 50\) · PASS)(?=[\s\S]*FullStackTest · \(711, 50\) · \(711, 50\) · PASS)(?![\s\S]*FAIL)", ("PASS", "FAIL")),
 ("by-name-labelled", "L3", r"^  the NAME rule \(a name rule, not a layer\): a class counts when its simple name contains one of these 20 words: Authority .* Tls$", None),
 ("by-name-count", "L3", r"^  BY NAME: 29 classes / 88 tests of 51 / 192 \(the name rule above\)$", ("29 classes / 88 tests", "32 classes / 97 tests")),
 ("by-name-plant-moves", "L3", r"^  PLANT word \(the rule's last word dropped in memory\): BY NAME: (?!29 classes / 88 tests)\d+ classes / \d+ tests", (r"BY NAME: 28 classes / 86 tests", "BY NAME: 29 classes / 88 tests")),
 ("base-core-no-tests", "L4", r"^  tiffinbox-core's Surefire in this run: [^\n]*No tests to run\. · reports: 0$\n  files under tiffinbox-core/src/test in after/: 0 ", ("files under tiffinbox-core/src/test in after/: 0", "files under tiffinbox-core/src/test in after/: 1")),
 ("base-arglines", "L4", r"^    tiffinbox-client/pom\.xml:22:.*\n    tiffinbox-issuer/pom\.xml:21:.*\n    tiffinbox-web/pom\.xml:21:.*\n  tiffinbox-core/pom\.xml sets an argLine: 0$", ("tiffinbox-core/pom.xml sets an argLine: 0", "tiffinbox-core/pom.xml sets an argLine: 1")),
 ("exercise-broken-upper", "exercise", r"^broken: rc 1 · maven exit 0 · class annotations: @TiffinBoxSpringTest · the assertion line in the source: 1 · Surefire: tests 1 · failures\+errors 0 · census row: MonthlyBillTest · 1 · ctx#1 · 702 / 50 · none · full MOCK · layer counts of this run: [^\n]*full MOCK 1 / 1[^\n]* · NOT SOLVED - the question still rides the whole application \(full MOCK\)$", ("702 / 50 · none · full MOCK", "250 / 21 · none · slice")),
 ("exercise-solution-down", "exercise", r"^solution: rc 0 · maven exit 0 · class annotations: none · the assertion line in the source: 1 · Surefire: tests 1 · failures\+errors 0 · census row: MonthlyBillTest · 1 · none · - · - · no context · layer counts of this run: no context 1 / 1, [^\n]*full MOCK 0 / 0[^\n]* · SOLVED$", ("no context 1 / 1", "no context 0 / 0")),
 ("exercise-near-miss-assertion", "exercise", r"^near-miss-no-assertion: rc 1 · .*the assertion line in the source: 0 · .* · REFUSED - near miss: moved down with the assertion removed ", None),
 ("exercise-near-miss-deleted", "exercise", r"^near-miss-deleted: rc 1 · .*Surefire: tests none · .* · REFUSED - near miss: the test deleted \(no report for MonthlyBillTest\)$", None),
 ("offline-every-log", "exercise", r"^this run's Maven logs \(core, verify, exercise\): [56] · lines 'Downloading from' in them: 0$", ("in them: 0", "in them: 2")),
 ("exercise-words", "words", r"^solution sentence words: (?:[1-9]|1\d|2[0-5]) · question words: (?:[1-9]|1[0-6])$", ("solution sentence words: ", "solution sentence words: 3")),
 ("stale-brief-layers", "stale", r"^    plain JUnit \(no context\): brief 1/3 · this receipt 1/3 · EQUAL$(?:.*\n)*?^    full RANDOM_PORT: brief 24/81 · this receipt 24/81 · EQUAL$", ("this receipt 24/81 · EQUAL", "this receipt 24/80 · MOVED")),
 ("stale-u22-quoted", "stale", r"^    U22 :53 byte-exact: > \"That is the rule\. A duration is never a fact\.\"$\n    U22 :66 byte-exact: N runs, with N stated  ·  the warm-up stated  ·  the machine named  ·  every flag pinned$", None),
 ("stale-pyramid-hunt", "stale", r"^    files read: [1-9]\d* · hits: \d+$", None),
 ("stale-c11-7", "stale", r"^    maven-failsafe-plugin lines in \.\./c11-unit04/after/tiffinbox-web/pom\.xml: 0 · the execution that runs \*\*/\*IT\.java: :\d+ container-tests ", None),
 ("scan-clean", "scan", r"^files scanned: \d+ · CLEAN ", ("· CLEAN ", "· HITS ")),
 ("scan-plants", "scan", r"^plant1 -> exit 1 · HIT [^\n]*\n(?:plant(?:[2-9]|10) -> exit 1 · HIT [^\n]*\n){9}plant0 -> exit 0 · files scanned: 1 · CLEAN ", None),
 ("secrets-gates", "scan", r"^secrets gate v3 [^\n]*CLEAN\n[^\n]*REFUSED\nsecrets gate v4 [^\n]*CLEAN\n[^\n]*REFUSED\n  secrets05 exit 0$", None),
 ("masked", "core", r"\A(?![\s\S]*(?:/tmp/c11u05\.|pid=\d|127\.0\.0\.1:\d{2,5}\b))", None),
 ("readme-hook", "README", r"^- Hook, only as captured: of the 192 tests the package phase runs, 171 start the whole application; 3 start none\.$", ("171 start", "172 start")),
 ("readme-table", "README", r"^\| full MOCK \| 22 / 90 \| contexts \d+ · beans 702 ", None),
 ("readme-timings-not-measured", "README", r"\*\*The timings are not measured\*\* \(C11-19 UNPAID\)", None),
]
if VER:
 C += [
  ("verify-maven-cleanup", "verify", r"^verify: maven exit 0 · Testcontainers sessions seen \d+ · container starts by those sessions 6 · left after the run 0 \(removed by session id\) · volumes unchanged: yes · images unchanged: yes$", ("left after the run 0", "left after the run 2")),
  ("verify-loopback", "verify", r"^verify: containers with Ports 6 · one published port each, on loopback only: 6 · other: 0$", ("on loopback only: 6 · other: 0", "on loopback only: 5 · other: 1")),
  ("verify-cut", "verify", r"^verify: the log cut at the container-tests execution's line: found 1 · census class lines before / after the cut: \d+ / 6$", None),
  ("l2-slices", "verify", r"^verify:   +LAYER slice: 5 / 14 · contexts 5 ", ("LAYER slice: 5 / 14", "LAYER slice: 6 / 15")),
  ("l2-full", "verify", r"^verify:   +LAYER full RANDOM_PORT: 1 / 1 · contexts 1 · [^\n]*web server TomcatWebServer$", ("full RANDOM_PORT: 1 / 1", "full RANDOM_PORT: 0 / 0")),
  ("l2-sum", "verify", r"^verify:   +SUM of the layers: 6 classes / 15 tests · the reports' totals 6 / 15 · EQUAL$", ("EQUAL$", "DIFFER")),
  ("l2-172-of-207", "verify", r"^verify: DERIVED \(both executions of this verify run, default-test \+ container-tests\): tests that start the whole application 172 of 207 · of them in container-tests: 1$", ("172 of 207", "171 of 207")),
  ("l2-sessions-everywhere", "verify", r"^verify: container-tests classes on a full context: 1 · SessionsEverywhereIT \(1 test\)$", None),
  ("verify-masked", "verify", r"\A(?![\s\S]*(?:127\.0\.0\.1:\d{2,5}\b|sha256:[0-9a-f]{8}|sessionId|/tmp/c11u05\.))", None),
  ("readme-l2-measured", "README", r"^\*\*MEASURED \(containers on, loopback: 6 containers, one published port each\)\.\*\* ", None),
 ]
else:
 C += [("readme-l2-not-measured", "README", r"^\*\*NOT MEASURED on this tree\*\* .*no slide and no spoken word carries 6 / 15", ("NOT MEASURED", "MEASURED"))]
B = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
try:
    ns = {}; exec(open(os.path.join(B, "dur11.py")).read().split('if __name__')[0], ns)
    def durhits(t): return len(list(ns["DUR_WORDS"].finditer(t))) + len(list(ns["DUR_PHRASES"].finditer(t)))
    F["dur11"] = f"dur11 hits in README.md: {durhits(F['README'])}"
    F["dur11-plant"] = durhits(F["README"] + "\nThe second test is fast and takes ten seconds.\n")
except Exception as e:
    F["dur11"] = f"dur11 could not run: {e!r}"; F["dur11-plant"] = 0
C.append(("readme-dur11", "dur11", r"^dur11 hits in README\.md: 0$", None))
bad = broken = 0
for name, cap, rx, wrong in C:
    t = F.get(cap, "")
    m = re.search(rx, t, re.M); ok = bool(m)
    if name in ("masked", "verify-masked"): pt = t + "\n  bind 127.0.0.1:54321\n"
    elif name == "layer-each-class-one-row": pt = t + "\n  STOP com.tiffinbox.web.X: layers ['full MOCK', 'slice']\n"
    elif name == "readme-dur11": pt = f"dur11 hits in README.md: {F['dur11-plant']}"
    elif name == "bean-check-pass": pt = t.replace("PASS", "FAIL", 1)
    elif m and m.group(0): pt = t[:m.start()] + "PLANTED" + t[m.end():]
    else: pt = "PLANTED"
    pok = bool(re.search(rx, pt, re.M))
    wp = ""
    if wrong:
        wt = re.sub(wrong[0], wrong[1], t, count=1, flags=re.M); wok = bool(re.search(rx, wt, re.M)) and wt != t
        wfail = wt == t
        wp = " · wrong-figure plant: " + ("NOT APPLIED (BROKEN)" if wfail else ("red" if not wok else "STILL GREEN (BROKEN)"))
        broken += wok or wfail
    print(f"CHECK {name} [{cap}]: {'PASS' if ok else 'FAIL'} · plant: {'red' if not pok else 'STILL GREEN (BROKEN)'}{wp}")
    bad += not ok; broken += pok
print(f"checks {len(C)} · failing {bad} · broken (green on their plant) {broken}")
sys.exit(1 if bad or broken else 0)
