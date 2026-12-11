#!/usr/bin/env python3
"""chk01.py — Course 11 unit 01's checks over its own captures and README (run by receipts.sh after the captures exist; unit 02's chk02.py
shape). Each check names the capture (or capture block) it reads and a regex (MULTILINE) that must match. Then each check's PLANT: the text
with the check's first match replaced by "PLANTED" - the check must go red on it (a check that cannot fail is reported BROKEN). Checks that
DISTINGUISH carry a second regex that must NOT match (the wrong answer's shape) and a sample of that shape: written into the text, it must
turn the check red. usage: chk01.py UNITDIR"""
import re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("tree", "core", "exercise", "stale", "scan")}; F["README"] = rd("README.md")
core = F["core"]
def cut(a, b):
    i, j = core.find(a), core.find(b)
    return core[i:j] if i >= 0 and j > i else ""
F["cen"] = cut("== CENSUS run", "== PLANTS run"); F["pla"] = cut("== PLANTS run", "== SOURCE READS"); F["src"] = cut("== SOURCE READS", "\ncore01 exit")
for c in ("ProbeEnvMockTest", "FullStackTest", "FeedTest", "ProbeEnvRandomportTest", "ProbeEnvNoneTest", "ProbeMainMethodTest"):
    m = re.search(r"^  " + c + r": tests .*?(?=^  \w+: tests |^  the witness's last line)", F["cen"], re.M | re.S)
    F["b:" + c] = m.group(0) if m else ""
NOSERVER = "context class GenericWebApplicationContext · web server: none"
C = [
 # tree
 ("tree-equal", "tree", r"^\.\./c11-tiffinbox = \.\./c11-unit02/after byte for byte \(target/ excluded\): yes$", None, None),
 ("tree-git-equal", "tree", r"^git tree ids at HEAD: HEAD:c11-tiffinbox (13cf27c9[0-9a-f]{32}) · HEAD:c11-unit02/after \1$", None, None),
 ("tree-no-copy-no-harness", "tree", r"0 of before/ after/ present\)\n(?:.*\n)*harness files under .*: 0$", None, None),
 ("tree-no-timing-file", "tree", r"TIMING TRIES\): 0 found$", None, None),
 # (1) census: the hook and FullStackTest
 ("hook-mock-702", "b:ProbeEnvMockTest", r"ctx#\d+ NEW · beans 702 · TiffinBox's \(com\.tiffinbox\) 50\n    mocks 0 \[\]\n    " + NOSERVER, r"TomcatWebServer",
  "\n    context class AnnotationConfigServletWebServerApplicationContext · web server: TomcatWebServer\n"),
 ("fullstack-711", "b:FullStackTest", r"ctx#\d+ NEW · beans 711 · TiffinBox's \(com\.tiffinbox\) 50\n    mocks 1 \[customerRepository\]\n    context class AnnotationConfigServletWebServerApplicationContext · web server: TomcatWebServer", None, None),
 ("fullstack-conditions", "b:FullStackTest", r"condition report: positive 329 · negative 200 · unconditional 15 · exclusions 22$", None, None),
 ("fullstack-filters-named", "b:FullStackTest", r"filters: getBeanNamesForType\(Filter\.class, includeNonSingletons=true, allowEagerInit=false\) = 4 \(eager, allowEagerInit=true: \d+\) · FilterRegistrationBean beans 5 · SecurityFilterChain beans 1$", None, None),
 ("fullstack-three-annotations", "src", r"FullStackTest's class annotations: @SpringBootTest @AutoConfigureRestTestClient · field annotations: @Autowired @MockitoBean$", None, None),
 ("bind-matched", "b:FullStackTest", r"bind: the web server's own port among the fork's listeners \(matched before masking\): yes \[127\.0\.0\.1:<port>\]$", r"\(matched before masking\): NO",
  "\n    bind: the web server's own port among the fork's listeners (matched before masking): NO\n"),
 ("argline-s1120", "cen", r"contained in the fork's JVM arguments as one run: yes \(S11\.20\)", None, None),
 # (2) three environments
 ("randomport-707-tomcat", "b:FeedTest", r"ctx#1 NEW · beans 707 · TiffinBox's \(com\.tiffinbox\) 50\n(?:.*\n)*?    context class AnnotationConfigServletWebServerApplicationContext · web server: TomcatWebServer", None, None),
 ("randomport-probe-reuses", "b:ProbeEnvRandomportTest", r"ctx#1 reused · beans 707 · TiffinBox's \(com\.tiffinbox\) 50 · the context FeedTest loaded", None, None),
 ("none-refused-httpsecurity", "b:ProbeEnvNoneTest", r"tests 1 · failures 0 · errors 1 · skipped 0\n    context: FAILED to load · \d+ 'Caused by' lines:\n      Caused by: .*'tiffinBoxChain'.*No qualifying bean of type 'org\.springframework\.security\.config\.annotation\.web\.builders\.HttpSecurity' available", r"ctx#\d+ NEW",
  "\n    ctx#4 NEW · beans 400 · TiffinBox's (com.tiffinbox) 43\n"),
 # (3) useMainMethod
 ("main-method-refused", "b:ProbeMainMethodTest", r"Caused by: java\.lang\.IllegalStateException: Cannot use main method as no @SpringBootConfiguration-annotated class is available$", None, None),
 ("main-line-455", "src", r"TiffinBoxApp\.java: @SpringBootApplication 0 · @SpringBootConfiguration 0 · .* · a main method 0\n  TiffinBoxServer\.java: :445 kitchen\.close\(\); · :455 public static void main", None, None),
 # (4) virtual threads at rest, and its plant
 ("virtual-rest-0", "cen", r"\A(?:(?!virtual threads at rest after the class \(jcmd JSON dump of the fork\): [1-9])[\s\S])*virtual threads at rest after the class \(jcmd JSON dump of the fork\): 0(?:(?!virtual threads at rest after the class \(jcmd JSON dump of the fork\): [1-9])[\s\S])*\Z", None, None),
 ("virtual-plant-caught", "pla", r"^  PlantVirtualTest: .*\n(?:    .*\n)*?    virtual threads at rest after the class \(jcmd JSON dump of the fork\): 1 ", None, None),
 ("kitchen-lines", "src", r"application\.yaml: :58 threads: :59 virtual: :60 enabled: true\n  BillingRuns\.java: :108 Thread\.ofVirtual\(\)\.start.* · Dashboard\.java \(tiffinbox-core\): :50 ", None, None),
 # (5) outbound, and its plant
 ("outbound-0", "cen", r"^  outbound: sampler pids 1 · non-loopback remote ends, deduplicated per pid: 0$", r"outbound-new|deduplicated per pid: [1-9]",
  "\n  outbound: sampler pids 1 · non-loopback remote ends, deduplicated per pid: 1 ['UDP -> 192.0.2.1:22109']\n"),
 ("outbound-samples-fixed", "cen", r"outbound sampler: 1 samples in this class \(18 in the fork so far\), non-loopback remote ends in the fork so far 0\n  the witness's last line", None, None),
 ("outbound-plant-caught", "pla", r"^  outbound: sampler pids 1 · non-loopback remote ends, deduplicated per pid: 1 \['UDP -> 192\.0\.2\.1:22109'\]$", None, None),
 ("outbound-classifier", "cen", r"loopback \[127\.0\.0\.1, \[::127\.0\.0\.1\], \[::ffff:127\.0\.0\.1\], \[::1\], localhost\] outbound \[192\.0\.2\.1, \[2001:db8::1\], 10\.0\.0\.127\]$", None, None),
 # (6) Course 6's lines read
 ("course6-94", "core", r'^  :94 "the slice holds a hundred and thirty beans, seven of them TiffinBox\'s, on Boot four point one, here"$', None, None),
 # (7) exercise
 ("ex-broken", "exercise", r"^broken: rc 1 · .*webEnvironment NONE · report: tests 1 errors 1 failures 0 · FAIL: the context did not load: No qualifying bean of type '[\w.]*HttpSecurity'$", None, None),
 ("ex-solution", "exercise", r"^solution: rc 0 · maven exit 0 · webEnvironment NONE · report: tests 1 errors 0 failures 0 · PASS: NONE, loaded: beans=\d+ tiffinbox=\d+ · AnnotationConfigApplicationContext · web server: none", r"^solution: .*Web",
  "\nsolution: rc 0 · maven exit 0 · webEnvironment NONE · report: tests 1 errors 0 failures 0 · PASS: NONE, loaded: beans=702 tiffinbox=50 · GenericWebApplicationContext · web server: none\n"),
 ("ex-near-miss-mock", "exercise", r"^near-miss-mock: rc 1 · maven exit 0 · webEnvironment MOCK · report: tests 1 errors 0 failures 0 · FAIL: REFUSED: MOCK - it loads \(beans=702 tiffinbox=50\)", None, None),
 ("ex-near-miss-security-only", "exercise", r"^near-miss-security-only: rc 1 · .*FAIL: the context did not load: No qualifying bean of type '[\w.]*UserDetailsService'$", None, None),
 # (8) stale
 ("stale-listed", "stale", r"^    FeedTest: table 711 / 50 · this census 707 / 50 · STALE\n    FullStackTest: table 711 / 50 · this census 711 / 50 · EQUAL", None, None),
 # masking: no pid, no raw port in any hashed capture
 ("masked", "core", r"\A(?![\s\S]*(?:pid=\d|sampler-pid|127\.0\.0\.1:\d{2,5}\b|\]:\d{4,5}\b))", None, None),
 # scan, secrets
 ("scan-clean", "scan", r"^files scanned: \d+ · CLEAN ", None, None),
 ("scan-plants", "scan", r"^" + r"".join(f"plant{i} -> exit 1 .*\n" for i in range(1, 11)) + r"plant0 -> exit 0 ", None, None),
 ("secrets-gates", "scan", r"^secrets gate v3 \(\d+ patterns\): \d+ files · lines hit 0 · CLEAN\nsecrets gate v3 PLANT[^\n]*REFUSED\nsecrets gate v4 \(\d+ patterns\): \d+ files · lines hit 0 · CLEAN\nsecrets gate v4 PLANT[^\n]*REFUSED$", None, None),
 # README
 ("readme-hook", "README", r"\*\*702 beans, 50 of them TiffinBox's\*\*, context class\n  `GenericWebApplicationContext`, web server: none", None, None),
 ("readme-newer-ga", "README", r"Spring Boot 4\.2\.0 is GA \(2026-11-19\) and is not adopted", None, None),
 ("readme-not-measured", "README", r"The timings are not\n  measured: qualifying `u01\.timing` files: 0", None, None),
 ("readme-no-duration-word", "README", r"\A(?![\s\S]*\b(fast|slow|crawl|quick|seconds?|minutes?)\b)", None, None),
]
# Course 11's duration gate itself (testing-spring-apps/_builders/dur11.py: DUR_WORDS + DUR_PHRASES) over the README, as one more check
import os
B = os.environ.get("C11_BUILDERS", "/Users/viveksingh/Downloads/Youtube Content/LearnProgrammingWithVivek/testing-spring-apps/_builders")
try:
    ns = {}; exec(open(os.path.join(B, "dur11.py")).read().split('if __name__')[0], ns)
    def durhits(t): return len(list(ns["DUR_WORDS"].finditer(t))) + len(list(ns["DUR_PHRASES"].finditer(t)))
    F["dur11"] = f"dur11 hits in README.md: {durhits(F['README'])}"
    F["dur11-plant"] = durhits(F["README"] + "\nThe second test is fast and takes ten seconds.\n")
except Exception as e:
    F["dur11"] = f"dur11 could not run: {e!r}"; F["dur11-plant"] = 0
C.append(("readme-dur11", "dur11", r"^dur11 hits in README\.md: 0$", None, None))
bad = broken = 0
for name, cap, rx, neg, sample in C:
    t = F.get(cap, "")
    m = re.search(rx, t, re.M)
    ok = bool(m) and not (neg and re.search(neg, t, re.M))
    if name == "readme-no-duration-word": pt = t + "\nthe second test is fast\n"
    elif name == "masked": pt = t + "\n  bind 127.0.0.1:54321\n"
    elif name == "readme-dur11": pt = f"dur11 hits in README.md: {F['dur11-plant']}"
    elif name == "virtual-rest-0": pt = t + "\n    virtual threads at rest after the class (jcmd JSON dump of the fork): 1 · \n"
    elif m and m.group(0): pt = t[:m.start()] + "PLANTED" + t[m.end():]
    else: pt = "PLANTED"
    pm = re.search(rx, pt, re.M); pok = bool(pm) and not (neg and re.search(neg, pt, re.M))
    nplant = ""
    if neg and sample:
        nt = t + sample; nm = re.search(rx, nt, re.M); nok = bool(nm) and not re.search(neg, nt, re.M)
        nplant = " · distinguish plant: " + ("red" if not nok else "STILL GREEN")
        broken += nok
    print(f"CHECK {name} [{cap}]: {'PASS' if ok else 'FAIL'} · plant: {'red' if not pok else 'STILL GREEN (BROKEN)'}{nplant}")
    bad += not ok; broken += pok
print(f"checks {len(C)} · failing {bad} · broken (green on their plant) {broken}")
sys.exit(1 if bad or broken else 0)
