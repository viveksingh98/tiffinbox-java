#!/usr/bin/env python3
"""chk04.py — Course 11 unit 04's checks over its own captures and README (run by receipts.sh after the captures exist; re-runnable alone on
the shipped captures: python3 -I -B harness/chk04.py c11-unit04). Each check names the text it reads (a capture, or one row's block of the
core capture) and a test: a regex (MULTILINE) that must match, or a count. Then each check's PLANT: its first match replaced by "PLANTED" (or
the check's own named plant: one value changed) - the check must go red on it (a check that cannot fail is reported BROKEN) AND every OTHER
check must stay green on the planted text (a plant that turns another check red is reported: those two checks cannot be told apart).
Checks that DISTINGUISH carry the wrong answer's shape (the brief's figure, an unmasked token): written into the text, it must turn them red.
usage: chk04.py UNITDIR"""
import re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("build", "core", "verify", "exercise", "scan")}; F["README"] = rd("README.md")
def blocks(F):
    out = dict(F)
    for r in ("table", "mask", "enforce", "twobeans", "nested", "base", "leak", "testyaml1", "testyaml2"):
        m = re.search(r"^== row " + re.escape(r) + r" ·.*?(?=^== row |^ROW testyaml:|^core04 exit|\Z)", F["core"], re.M | re.S)
        out["row:" + r] = m.group(0) if m else ""
    return out
def cnt(rx, n):  # a count check: exactly n lines match rx
    return lambda t: len(re.findall(rx, t, re.M)) == n
OV = r"^U04 OVERRIDE "
C = [  # (name, text, test, plant (old, new) or None = first match -> PLANTED, wrong-answer sample or None)
 # build
 ("trees", "build", r"^after/ = \.\./c11-tiffinbox byte for byte \(target/ excluded\): yes\nbefore/ = \.\./c11-unit02/after byte for byte \(target/ excluded\): yes$", None, None),
 ("diff-20-files", "build", r"^  files: 20 · added lines \(\^\+\[\^\+\]\): 39 · removed lines \(\^-\[\^-\]\): 38 · new files: 1$", None, None),
 ("no-main-code", "build", r"^  main code files in the diff \(src/main or a pom\.xml\): 0$", None, None),
 ("no-harness-in-anchor", "build", r"^  harness files under after/ and \.\./c11-tiffinbox \([^)]*\): 0$", None, None),
 ("no-test-application-yaml", "build", r"^  src/test/resources/application\.yaml in after/: 0$", None, None),
 # core (1)
 ("edit-remade", "core", r"^  apply04: 1 file added, 19 classes moved to @TiffinBoxSpringTest\n  the re-made tree = after/ \(target/ excluded\): yes$", None, None),
 ("edit-equals-batch-diff", "core", r"^  diff before/ -> after/ = harness/edit/u04-edit-set\.diff \([^)]*\): yes · files 20 · \+39 -38$", None, None),
 ("plain-line-left", "core", r"^  classes carrying the plain line before / after: 21 / CustomerBillsTest\.java OidcLogoutTest\.java TiffinBoxSpringTest\.java · classes on @TiffinBoxSpringTest after: 19$", None, None),
 ("jar-equal", "core", r"^  before: maven exit 0 · jar md5 46a656e2d029831b705688270d6c2858 · BOOT-INF/lib jars 192\n  after: maven exit 0 · jar md5 46a656e2d029831b705688270d6c2858 · BOOT-INF/lib jars 192$", None, None),
 ("per-class-equal", "core", r"^  before: 51 classes · 192 tests · 0 failures\+errors · 0 skipped\n  after: 51 classes · 192 tests · 0 failures\+errors · 0 skipped\n  classes whose test names or count differ: 0\n  PER-CLASS EQUAL$", None, None),
 ("per-class-plant-differs", "core", r"^  classes whose test names or count differ: 1 · \w+\n  PER-CLASS DIFFER$", None, None),
 ("witness-15-equal", "core", r"^  -- the witness's lines, after: 15\n(?:    context cache: .*\n){14}    context cache: 15 contexts loaded in this test JVM, 15 held, last by OAuth2ProfileYamlTest\n  the witness's lines before/ = after/ byte for byte: yes$", None, None),
 ("census-equal", "core", r"^  census per class \(ctx# \+ beans \+ TiffinBox's\): before (\d+) classes · after \1 classes · EQUAL\n  ctx#1 after: 19 classes · beans / TiffinBox's 702/50 · contexts 15$", None, None),
 ("census-key-equal", "core", r"^  ctx#1's key line \(CENSUS key, identity hashes masked\) md5: before ([0-9a-f]{32}) · after \1 · equal$", None, None),
 # (2) override table, (5) profile, (7) runner, (3) the default without enforceOverride, the Filter count
 ("table-green", "row:table", r"^== row table · adds: [^\n]* · maven exit 0$(?=(?:.*\n)*?classes with failures or errors: 0$)", (" · maven exit 0\n", " · maven exit 1\n"), None),
 ("real-proxy-cache", "row:table", OV + r"real \(no override\) · proxy=true · mock=false · spy=false · cacheEntryAfterTwoCalls=true · sameResultObject=true ", None, None),
 ("mock-no-cache-3-calls", "row:table", OV + r"@MockitoBean · proxy=false · mock=true · spy=false · cacheEntryAfterTwoCalls=false · sameResultObject=false · findAll invocations recorded=3 ", None,
  "U04 OVERRIDE @MockitoBean · proxy=false · mock=true · spy=false · cacheEntryAfterTwoCalls=false · sameResultObject=false · findAll invocations recorded=2 · class=x"),
 ("spy-keeps-cache", "row:table", OV + r"@MockitoSpyBean · proxy=true · mock=true · spy=true · cacheEntryAfterTwoCalls=true · sameResultObject=true · findAll invocations recorded=2 ", None, None),
 ("testbean-no-cache", "row:table", OV + r"@TestBean \(its factory returns a plain Mockito mock\) · proxy=false · mock=true · spy=false · cacheEntryAfterTwoCalls=false · sameResultObject=false · findAll invocations recorded=3 ", None, None),
 ("spy-on-final", "row:table", OV + r"@MockitoSpyBean on public final TiffinBoxServer \(final: true\) · spy=true ", None, None),
 ("profile-cooks-2-literal-wins", "row:table", r"^U04 PROFILE cooks=2 · token=not-the-real-token \(the annotation's properties= literal\) · probe\.local=null · probe\.testyaml=from-application-test-yaml · activeProfiles=test$", None, None),
 ("no-profile-cooks-3", "row:table", r"^U04 ENV cooks=3 · token=not-the-real-token \(the annotation's properties= literal\) · probe\.local=null · probe\.testyaml=null · activeProfiles=$", None, None),
 ("runner-redis-1-0", "row:table", r"^U04 RUNNER spring\.cache\.type=redis: RedisCacheConfiguration beans=1 · beans in the runner's context=11\nU04 RUNNER without the property: RedisCacheConfiguration beans=0 · beans in the runner's context=8$", None, None),
 ("nobean-default-mock", "row:table", r"^U04 NOBEAN default \(enforceOverride=false\): context loaded · Leaderboard beans=1 · a mock=true$", None, None),
 ("filters-4", "row:table", r"^U04 FILTERS getBeanNamesForType\(Filter, true, false\) = 4 \[characterEncodingFilter, formContentFilter, requestContextFilter, springSecurityFilterChain\]$", None,
  "U04 FILTERS getBeanNamesForType(Filter, true, false) = 5 [a, b, c, d, e]"),
 # the mask plant (secrets): the profile yaml's token wins and must print as its shape only
 ("mask-prints-shape", "row:mask", r"^U04 MASKPLANT cooks=2 · token=<masked> \(shape: 26 chars, \[a-z-\]\+\) · probe\.local=null · probe\.testyaml=from-application-test-yaml · activeProfiles=test$", None,
  "U04 MASKPLANT cooks=2 · token=abcdefghij-klmnopqrst-uvwxy · probe.local=null · probe.testyaml=from-application-test-yaml · activeProfiles=test"),
 # (3) the two exceptions (the top-level exception line; its "Caused by:" twin is printed too and is not what the check reads)
 ("enforce-refused", "row:enforce", r"^== row enforce · .* · maven exit 1\n(?:.*\n)*?EXCEPTION LINE: (?:Caused by: )?java\.lang\.IllegalStateException: Unable to override bean: there are no beans of type com\.tiffinbox\.web\.Leaderboard \(as required by field 'ProbeU04EnforceTest\.leaderboard'\)\.", None, None),
 ("two-beans-found-4", "row:twobeans", r"^EXCEPTION LINE: java\.lang\.IllegalStateException: Unable to select a bean to override: found 4 beans of type jakarta\.servlet\.Filter \(as required by field 'ProbeU04TwoBeansTest\.filter'\): \[requestContextFilter, formContentFilter, characterEncodingFilter, springSecurityFilterChain\]$", None,
  "EXCEPTION LINE: java.lang.IllegalStateException: Unable to select a bean to override: found 5 beans of type jakarta.servlet.Filter (as required by field 'ProbeU04TwoBeansTest.filter'): [a, b, c, d, e]"),
 # (4) nested vs top-level @TestConfiguration: both in the same 11 of 15 contexts
 ("nested-green-15", "row:nested", r"^suite totals \(the web module's last Surefire result line\): 193 tests · 0 failures · 0 errors · 0 skipped$(?=(?:.*\n)*?contexts printed: 15 · )", None, None),
 ("nested-scanned-11", "row:nested", cnt(r"^ctx#\d+: .* probeTopBean=true probeNestedBean=true$", 11), ("probeTopBean=true probeNestedBean=true", "probeTopBean=true probeNestedBean=false"), None),
 ("top-absent-4", "row:nested", cnt(r"^ctx#\d+: .* probeTopBean=false probeNestedBean=false$", 4), ("probeTopBean=false probeNestedBean=false", "probeTopBean=true probeNestedBean=false"), None),
 # (6) base / leak / test yaml (one denominator: 192 + ProbeU04EnvTest = 193)
 ("base-green-cooks-3", "row:base", r"^suite totals \(the web module's last Surefire result line\): 193 tests · 0 failures · 0 errors · 0 skipped\n(?:.*\n)*?contexts printed: 15 · cooks values across them: \['3'\]$", None, None),
 ("leak-green", "row:leak", r"^suite totals \(the web module's last Surefire result line\): 193 tests · 0 failures · 0 errors · 0 skipped\nclasses reported: 52\nthe witness's last line: context cache: 15 contexts loaded in this test JVM, 15 held, ", None, None),
 ("leak-every-context", "row:leak", cnt(r"^ctx#\d+: .* · cooks=1 probe\.local=planted-local-yaml ", 15), ("cooks=1 probe.local=planted-local-yaml", "cooks=3 probe.local=null"), None),
 ("testyaml-hides-main", "row:testyaml1", r"^suite totals \(the web module's last Surefire result line\): 193 tests · 0 failures · 187 errors · 0 skipped\nclasses reported: 52\nthe witness's last line: context cache: RouteCoverageTest loaded no context \(187 lookups loaded nothing\); still 3 contexts loaded in this test JVM, 3 held\n(?:.*\n)*?contexts printed: 3 · cooks values across them: \['null'\]\n(?:.*\n)*?classes with failures or errors: 48 ", None, None),
 ("testyaml-stale-target", "core", r"^ROW testyaml: the planted src/test/resources/application\.yaml deleted; target/test-classes/application\.yaml present: yes\n== row testyaml2 · .* mvn args: test -pl tiffinbox-web -am · maven exit 1\nsuite totals \(the web module's last Surefire result line\): 193 tests · 0 failures · 187 errors · 0 skipped$", None, None),
 # (10) verify
 ("verify-containers", "verify", r"^after: maven exit 0 · Testcontainers sessions seen 1 · container starts by those sessions 6 · left after the run 0 \(removed by session id\) · volumes unchanged: yes · images unchanged: yes$", None, None),
 ("verify-loopback", "verify", r"^after: containers with Ports 6 · one published port each, on loopback only: 6 · other: 0$", None, None),
 ("verify-counts", "verify", r"^after:   default-test: 51 classes · 192 tests · 0 failures · 0 errors · 0 skipped\nafter:   container-tests: 6 classes · 15 tests · 0 failures · 0 errors · 0 skipped$", None, None),
 # (8) exercise
 ("ex-broken", "exercise", r"^broken: rc 0 · maven exit 1 · 1 run · 1 failures · 0 errors · EXERCISE cacheEntryAfterTwoCalls=false · assertion lines 1 · REFUSED \(no cache entry after two calls\)$", None, None),
 ("ex-solution", "exercise", r"^solution: rc 0 · maven exit 0 · 1 run · 0 failures · 0 errors · EXERCISE cacheEntryAfterTwoCalls=true · assertion lines 1 · SOLVED$", None, None),
 ("ex-near-miss", "exercise", r"^near-miss-no-assertion: rc 0 · maven exit 0 · 1 run · 0 failures · 0 errors · EXERCISE cacheEntryAfterTwoCalls=false · assertion lines 0 · REFUSED \(the assertion was removed\)$", None, None),
 # scan + secrets
 ("scan-token-looked-for", "scan", r"^the profile yaml's token added to the values: yes ", None, None),
 ("scan-clean", "scan", r"^files scanned: \d+ · CLEAN \(0 generated values", None, None),
 ("scan-plants-1-10", "scan", "\n".join(rf"^plant{i} -> exit 1 · HIT <plant file>: .*$" for i in range(1, 11)), None, None),
 ("scan-plant-token", "scan", r"^plant11 -> exit 1 · HIT <plant file>: values 1 · ", None, None),
 ("scan-plant-masked-clean", "scan", r"^plant12 -> exit 0 · files scanned: 1 · CLEAN ", None, None),
 ("scan-control-clean", "scan", r"^plant0 -> exit 0 · files scanned: 1 · CLEAN ", None, None),
 ("secrets-clean-plant-refused", "scan", r"^secrets gate v3 \(\d+ patterns\): \d+ files · lines hit 0 · CLEAN\nsecrets gate v3 PLANT [^\n]*-> REFUSED\nsecrets gate v4 \(\d+ patterns\): \d+ files · lines hit 0 · CLEAN\nsecrets gate v4 PLANT [^\n]*-> REFUSED\n", None, None),
 # README
 ("readme-generated", "README", r"^<!-- generated by harness/readme04\.py from the captures; do not edit by hand -->$", None, None),
]
def ok(test, t):
    return test(t) if callable(test) else bool(re.search(test, t, re.M))
def plant(name, cap, test, pl, t):
    if pl: return t.replace(pl[0], pl[1], 1) if pl[0] in t else "PLANTED"
    m = re.search(test, t, re.M)
    return t[:m.start()] + "PLANTED" + t[m.end():] if m else "PLANTED"
B = blocks(F); base = {n: ok(te, B[c]) for n, c, te, _, _ in C}
bad = broken = 0
for name, cap, test, pl, wrong in C:
    t = B[cap]; g = base[name]
    # the plant goes into the capture the block came from, then every check is re-read
    F2 = dict(F); src = cap.split(":")[0] if not cap.startswith("row:") else "core"
    pt = plant(name, cap, test, pl, t)
    F2[src] = F[src].replace(t, pt, 1) if t else pt
    B2 = blocks(F2); red = [n for n, c, te, _, _ in C if base[n] and not ok(te, B2[c])]
    own = name in red; others = [n for n in red if n != name]
    note = ""
    if wrong:  # the right line replaced by the wrong answer's shape: the check must refuse it
        m = re.search(test, t, re.M)
        F3 = dict(F); F3[src] = F[src].replace(t, (t[:m.start()] + wrong + t[m.end():]) if m else wrong, 1) if t else wrong
        dred = not ok(test, blocks(F3)[cap])
        note = f" · wrong-answer plant (the right line replaced by the wrong figure): {'red' if dred else 'STILL GREEN'}"
        broken += not dred
    print(f"CHECK {name} [{cap}]: {'PASS' if g else 'FAIL'} · plant: {'red' if own else 'STILL GREEN (BROKEN)'}"
          + (f" · ALSO RED: {', '.join(others)}" if others else " · only this check red") + note)
    bad += not g; broken += (not own) + bool(others)
print(f"checks {len(C)} · failing {bad} · broken (green on their plant, or a plant that turns another check red) {broken}")
sys.exit(1 if bad or broken else 0)
