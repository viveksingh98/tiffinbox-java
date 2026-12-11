#!/usr/bin/env python3
"""chk03.py — Course 11 unit 03's checks over its own captures and README (run by receipts.sh after the captures exist; unit 01's chk01.py
shape). Each check names the capture (or capture block) it reads and a regex (MULTILINE) that must match. Then each check's PLANT: the text
with the check's first match replaced by "PLANTED" - the check must go red on it (a check that cannot fail is reported BROKEN). Checks that
DISTINGUISH carry a second regex that must NOT match (the wrong answer's shape) and a sample of that shape: written into the text, it must
turn the check red. The b2 checks run only when .r-b2.out exists; otherwise ONE check asserts the README says Block 2 is NOT MEASURED.
usage: chk03.py UNITDIR"""
import os, re, sys
u = sys.argv[1]
def rd(n):
    try: return open(f"{u}/{n}", encoding="utf-8").read()
    except OSError: return ""
F = {k: rd(f".r-{k}.out") for k in ("tree", "core", "b2", "exercise", "stale", "scan")}; F["README"] = rd("README.md")
B2 = os.path.exists(f"{u}/.r-b2.out")
core = F["core"]
def cut(t, a, b):
    i, j = t.find(a), t.find(b)
    return t[i:j] if i >= 0 and j > i else ""
F["web"] = cut(core, "== WEB run", "== CLIENT run"); F["cli"] = cut(core, "== CLIENT run", "== S11.21 bean check"); F["src"] = cut(core, "== SOURCE READS", "\ncore03 exit")
def blk(text, name):
    m = re.search(r"^  " + name + r" \([^)]*\): .*?(?=^  \w+ \([^)]*\): |^  the witness|^== |\Z)", text, re.M | re.S)
    return m.group(0) if m else ""
for c in ("ProbeEnvMockTest", "FeedTest", "ProbeWebMvcBareTest", "TiffinBoxWebTest", "ProbeDataJpaTest", "ProbeDataJdbcTest", "ProbeJsonTest",
          "ProbeDataRedisTest", "ProbeDataMongoTest", "ProbeDataElasticsearchTest"):
    F["b:" + c] = blk(F["web"], c)
F["b:ProbeRestClientTest"] = blk(F["cli"], "ProbeRestClientTest")
for c in ("RedisDatastoreIT", "MongoDatastoreIT", "ElasticsearchIT"):
    F["b2:" + c] = blk(F["b2"], c)
def row(beans, tb, imports, pos, neg):
    return (rf"ctx#\d+ NEW · beans {beans} · TiffinBox's \(com\.tiffinbox\) {tb}\n(?:    .*\n)*?    imports in its key: {imports}\b.*\n"
            rf"    conditions: positive {pos} · negative {neg} ")
NOWEB = r"webServer=none \(not a web-server context\)"
C = [
 # tree
 ("tree-equal", "tree", r"^\.\./c11-tiffinbox = \.\./c11-unit02/after byte for byte \(target/ excluded\): yes$", None, None),
 ("tree-git-equal", "tree", r"^git tree ids at HEAD: HEAD:c11-tiffinbox (13cf27c9[0-9a-f]{32}) · HEAD:c11-unit02/after \1$", None, None),
 ("tree-no-copy-no-harness", "tree", r"0 of before/ after/ present\)\n(?:.*\n)*harness files under .*: 0$", None, None),
 # Block 1: the census definition on the capture, the fork
 ("census-definition-printed", "web", r"^  census definition \(harness/census/Census\.java, one for every row\): beans = getBeanDefinitionNames\(\)\.length · ", None, None),
 ("argline-s1120", "web", r"contained in the fork's JVM arguments as one run: yes \(S11\.20\)", None, None),
 ("probes-outside-com-tiffinbox", "core", r"^  tw: java/census java/probe03 spring\.factories \(changed\)$", None, None),
 # the reference rows (= unit 01's)
 ("ref-mock-702", "b:ProbeEnvMockTest", row(702, 50, 0, r"\d+", r"\d+") + r"(?:.*\n)*?    cells: .*" + NOWEB, r"webServer=Tomcat",
  "\n    cells: DataSource=1 webServer=TomcatWebServer contextClass=X\n"),
 ("ref-feed-707", "b:FeedTest", row(707, 50, 0, r"\d+", r"\d+") + r"(?:.*\n)*?    cells: .*webServer=TomcatWebServer", None, None),
 ("bean-check-u02", "core", r"^  FeedTest · \(707, 50\) · \(707, 50\) · PASS$", r"· FAIL$", "\n  FullStackTest · (715, 53) · (711, 50) · FAIL\n"),
 # the slices
 ("web-bare-refused", "b:ProbeWebMvcBareTest", r"tests 1 · failures 0 · errors 1 · skipped 0\n    context: FAILED to load · \d+ 'Caused by' lines.*\n(?:      Caused by: .*\n)*      Caused by: org\.springframework\.beans\.factory\.NoSuchBeanDefinitionException: No qualifying bean of type 'com\.tiffinbox\.CustomerRepository' available", r"ctx#\d+ NEW",
  "\n    ctx#9 NEW · beans 240 · TiffinBox's (com.tiffinbox) 16\n"),
 ("web-own-250", "b:TiffinBoxWebTest", row(250, 21, 23, 78, 35) + r".*\n    mocks 5 \[.*\]\n    cells: DataSource=0 CacheManager=0 MockMvc=1 SecurityFilterChain=1 .*" + NOWEB, None, None),
 ("jpa-104", "b:ProbeDataJpaTest", row(104, 4, 13, 35, 21) + r"(?:.*\n)*?    cells: DataSource=1 CacheManager=0 MockMvc=0 SecurityFilterChain=0 EntityManagerFactory=1 .*" + NOWEB + r".*\n    DataSource: EmbeddedDataSourceProxy jdbc:h2:mem:<name>", None, None),
 ("jdbc-87", "b:ProbeDataJdbcTest", row(87, 3, 11, 35, 19) + r"(?:.*\n)*?    cells: DataSource=1 CacheManager=0 MockMvc=0 SecurityFilterChain=0 EntityManagerFactory=0 JdbcClient=1 .*" + NOWEB, None, None),
 ("json-41", "b:ProbeJsonTest", row(41, 1, 3, 12, 1) + r"(?:.*\n)*?    cells: DataSource=0 CacheManager=0 .*JsonMapper=1 .*" + NOWEB, None, None),
 ("json-round-trip", "b:ProbeJsonTest", r'^    U03 JSON read \{"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEG"\} -> Customer\[name=Ravi, mealsPerDay=2, pricePerMeal=120, mealType=VEG\]\n'
  r'    U03 JSON wrote Customer\[name=Ravi, mealsPerDay=2, pricePerMeal=120, mealType=VEG\] -> \{"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEG"\}\n'
  r'    U03 JSON round trip: written equals read text yes · read equals new Customer\(Ravi, 2, 120, VEG\) yes$', r"round trip: .*NO", "\n    U03 JSON round trip: written equals read text NO · read equals new Customer(Ravi, 2, 120, VEG) yes\n"),
 ("restclient-50", "b:ProbeRestClientTest", row(50, 0, 5, 20, 9) + r"(?:.*\n)*?    cells: DataSource=0 CacheManager=0 .*MockRestServiceServer=1 .*" + NOWEB, None, None),
 ("restclient-proxy-apart", "b:ProbeRestClientTest", r"^    not in that count .*: 1 bean\(s\) whose proxy implements a com\.tiffinbox interface: api:com\.tiffinbox\.client\.api\.ApiApi$", None, None),
 ("restclient-call", "b:ProbeRestClientTest", r'^    U03 RESTCLIENT one\("Ravi"\) through MockRestServiceServer -> 200 Ravi · server\.verify\(\) passed$', None, None),
 ("redis-39", "b:ProbeDataRedisTest", row(39, 0, 5, 15, 4) + r"(?:.*\n)*?    cells: DataSource=0 CacheManager=0 .*RedisConnectionFactory=1 StringRedisTemplate=1 .*" + NOWEB, None, None),
 ("redis-down-receipt", "b:ProbeDataRedisTest", r"^    U03 REDIS context started · template StringRedisTemplate · listeners on 22129 before the call \(lsof\): 0\n    U03 REDIS first call threw org\.springframework\.data\.redis\.RedisConnectionFailureException: Unable to connect to Redis$",
  r"first call returned", "\n    U03 REDIS first call returned\n"),
 ("redis-port-unbound-before", "core", r"the Redis stand-in port 22129: listeners before the run \(lsof\): 0 ", None, None),
 ("mongo-bare-refused", "b:ProbeDataMongoTest", r"context: FAILED to load .*\n(?:      Caused by: .*\n)*      Caused by: .*No qualifying bean of type 'org\.springframework\.data\.mongodb\.core\.MongoTemplate' available", r"ctx#\d+ NEW", "\n    ctx#9 NEW · beans 30 · TiffinBox's (com.tiffinbox) 0\n"),
 ("es-bare-refused", "b:ProbeDataElasticsearchTest", r"context: FAILED to load .*\n(?:      Caused by: .*\n)*      Caused by: .*No bean named 'elasticsearchTemplate' available", r"ctx#\d+ NEW", "\n    ctx#9 NEW · beans 30 · TiffinBox's (com.tiffinbox) 0\n"),
 ("yaml-excludes", "src", r"spring\.autoconfigure\.exclude entries 11 \(from :\d+\) · of them MongoDB's: 3 .* · Elasticsearch's: 7 ", None, None),
 ("web-source-mocks", "src", r"TiffinBoxWebTest\.java: class annotations :51 @WebMvcTest :52 @ContextConfiguration :53 @WithMockUser · @MockitoBean fields 5 ", None, None),
 # BLOCK item 3: the .imports reads - the files' union = the key, in every loaded row; a per-file count is not the total
 ("imports-union-equals-key", "core", r"\A(?![\s\S]*the same set: NO)[\s\S]*the same set: yes", r"the same set: NO", "\n      the files' entries, distinct: 22 · the key's auto-configurations 23 · the same set: NO\n"),
 ("imports-several-jars", "b:TiffinBoxWebTest", r"^      AutoConfigureWebMvc: (?:[\w.-]+\.jar \d+; ){2,}[\w.-]+\.jar \d+$", None, None),
 # masking
 ("masked", "core", r"\A(?![\s\S]*(?:pid=\d|MockitoMock\$[A-Za-z0-9]{6,}|127\.0\.0\.1:\d{2,5}\b|/tmp/c11u03\.))", None, None),
 # exercise
 ("ex-broken", "exercise", r"^broken: rc 1 · maven exit 1 · @JsonTest · report: tests 1 errors 1 failures 0 · FAIL: the context did not load: Field error in object 'tiffinbox' on field 'shutdownToken': rejected value \[null\]; default message \[must not be blank\]$", None, None),
 ("ex-solution", "exercise", r'^solution: rc 0 · maven exit 0 · @JsonTest\(properties = "tiffinbox\.shutdown-token=not-the-real-token"\) · report: tests 1 errors 0 failures 0 · PASS: loaded; round trip both ways: read \{"name":"Ravi",.*\} -> Customer\[name=Ravi, mealsPerDay=2, pricePerMeal=120, mealType=VEG\] · wrote Customer\[.*\] -> \{"name":"Ravi","mealsPerDay":2,"pricePerMeal":120,"mealType":"VEG"\}$', None, None),
 ("ex-near-miss-short", "exercise", r"^near-miss-short-token: rc 1 · maven exit 1 · .*FAIL: the context did not load: Field error in object 'tiffinbox' on field 'shutdownTokenLongEnough': rejected value \[false\]", None, None),
 ("ex-near-miss-no-round-trip", "exercise", r"^near-miss-no-round-trip: rc 1 · maven exit 0 · .* · report: tests 1 errors 0 failures 0 · FAIL: REFUSED: no round trip - .*read 0 and 0", r"^near-miss-no-round-trip: rc 0", "\nnear-miss-no-round-trip: rc 0 · maven exit 0 · PASS\n"),
 ("ex-sentence-25", "exercise", r'^the solution, in one sentence: "(?:\S+\s+){0,24}\S+"$', None, None),
 # stale
 ("stale-census-equal", "stale", r"^    FeedTest: table 707 / 50 · this census 707 / 50 · EQUAL$", None, None),
 ("stale-brief-rows", "stale", r"^    @RestClientTest CacheManager cell: brief 'not measured' \(found in the brief\) · this capture '0' · MOVED$", None, None),
 ("stale-titles", "stale", r"^    spring-web-mvc/scripts-and-decks/28-testing-the-web-layer\.md: title \"Unit 28 — Testing the Web Layer\" ", r": NOT FOUND$", "\n    rest-apis-done-right/scripts-and-decks/10-x.md: NOT FOUND\n"),
 ("course6-94", "stale", r'^    Course 6 U28 :94, .*: "the slice holds a hundred and thirty beans, seven of them TiffinBox\'s, on Boot four point one, here"$', None, None),
 # scan, secrets
 ("scan-clean", "scan", r"^files scanned: \d+ · CLEAN ", None, None),
 ("scan-plants", "scan", r"^" + r"".join(f"plant{i} -> exit 1 · HIT <plant file>: .*\n" for i in range(1, 11)) + r"plant0 -> exit 0 · files scanned: 1 · CLEAN ", None, None),
 ("scan-plant2-scratch", "scan", r"^plant2 -> exit 1 · HIT <plant file>: values \d+ · scratch path [1-9]", None, None),
 ("secrets-gates", "scan", r"^secrets gate v3 \(\d+ patterns\): \d+ files · lines hit 0 · CLEAN\nsecrets gate v3 PLANT[^\n]*REFUSED\nsecrets gate v4 \(\d+ patterns\): \d+ files · lines hit 0 · CLEAN\nsecrets gate v4 PLANT[^\n]*REFUSED$", None, None),
 # README
 ("readme-gloss", "README", r"\*\*A slice\*\* — a test annotation that loads one part of the application\.", None, None),
 ("readme-table-own-label", "README", r"^\| `@WebMvcTest` — \*\*the tree's own\*\* `TiffinBoxWebTest` .*\| 250 \| 21 \| 23 \|", None, None),
 ("readme-web-bare-refused", "README", r"^\| `@WebMvcTest` BARE from `WebSlice` \(`ProbeWebMvcBareTest`\) \| refused: `", None, None),
 ("readme-no-duration-word", "README", r"\A(?![\s\S]*\b(fast|slow|crawl|quick|seconds?|minutes?)\b)", None, None),
]
if B2:
 C += [
  ("b2-redis-56", "b2:RedisDatastoreIT", r"ctx#\d+ NEW · beans 56 · TiffinBox's \(com\.tiffinbox\) 4\n", None, None),
  ("b2-mongo-53", "b2:MongoDatastoreIT", r"ctx#\d+ NEW · beans 53 · TiffinBox's \(com\.tiffinbox\) 3\n", None, None),
  ("b2-es-54", "b2:ElasticsearchIT", r"ctx#\d+ NEW · beans 54 · TiffinBox's \(com\.tiffinbox\) 1\n", None, None),
  ("b2-imports-split", "b2:RedisDatastoreIT", r"imports in its key: 8 = 5 auto-configurations \+ 3 TiffinBox classes the test @Imports \(KitchenEvents, Leaderboard, RedisDatastore\)", None, None),
  ("b2-containers-loopback", "b2", r"^  containers with Ports 3 · one published port each, on loopback only: 3 · other: 0$", r"NOT loopback-only", "\n  the Redis container: Ports 0.0.0.0:<port>->6379/tcp -> NOT loopback-only / not one published port\n"),
  ("b2-cleanup", "b2", r"^  maven exit 0 · Testcontainers sessions seen 1 · container starts by those sessions 3 · left after the run 0 \(removed by session id\) · volumes unchanged: yes · images unchanged: yes$", None, None),
  ("b2-masked", "b2", r"\A(?![\s\S]*(?:127\.0\.0\.1:\d{2,5}\b|sha256:[0-9a-f]{8}|sessionId|/tmp/c11u03\.))", None, None),
  ("readme-b2-measured", "README", r"^## Block 2 — .* — MEASURED \(containers on, labelled\)$", None, None),
 ]
else:
 C += [("readme-b2-not-measured", "README", r"^## Block 2 — .* — NOT MEASURED on this tree$\n(?:.*\n)*?\*\*NOT MEASURED on this tree\*\* .*no slide and no spoken word carries 56 / 53 / 54", r"\| 56 \||\| 53 \||\| 54 \|", "\n| x | 56 | 4 |\n")]
# Course 11's duration gate itself (testing-spring-apps/_builders/dur11.py: DUR_WORDS + DUR_PHRASES) over the README, as one more check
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
    elif name in ("masked", "b2-masked"): pt = t + "\n  bind 127.0.0.1:54321\n"
    elif name == "readme-dur11": pt = f"dur11 hits in README.md: {F['dur11-plant']}"
    elif name == "imports-union-equals-key": pt = t + "\n      the files' entries, distinct: 22 · the key's auto-configurations 23 · the same set: NO\n"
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
