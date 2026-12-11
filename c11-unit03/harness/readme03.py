#!/usr/bin/env python3
"""readme03.py UNITDIR — writes UNITDIR/README.md from harness/README.tmpl: every {{name}} is a value read off a shipped capture (.r-*.out)
by the regexes below, and the two tables are built here from the captures' class blocks - never typed (unit 01's readme01.py, its names
re-pointed). A name whose regex finds nothing stops the generator (exit 1, README not written). The b2 part's table is filled only if
.r-b2.out exists; otherwise the README says Block 2 is NOT MEASURED on this tree. Prints the md5 it wrote."""
import hashlib, os, re, sys
u = sys.argv[1]
K = ["tree", "core", "exercise", "stale"] + (["b2"] if os.path.exists(f"{u}/.r-b2.out") else [])
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in K}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in K}

def blk(text, name):
    m = re.search(r"^  " + name + r" \([^)]*\): .*?(?=^  \w+ \([^)]*\): |^  the witness|^== |\Z)", text, re.M | re.S)
    return m.group(0) if m else ""

HEAD = {"ProbeEnvMockTest": None, "FeedTest": None, "ProbeWebMvcBareTest": "MockMvc", "TiffinBoxWebTest": "MockMvc",
        "ProbeDataJpaTest": "EntityManagerFactory", "ProbeDataJdbcTest": "JdbcClient", "ProbeJsonTest": "JsonMapper",
        "ProbeRestClientTest": "MockRestServiceServer", "ProbeDataRedisTest": "StringRedisTemplate", "ProbeDataMongoTest": "MongoTemplate",
        "ProbeDataElasticsearchTest": "ElasticsearchOperations", "RedisDatastoreIT": "StringRedisTemplate", "MongoDatastoreIT": "MongoTemplate",
        "ElasticsearchIT": "ElasticsearchOperations"}

def row(text, label, cls):
    b = blk(text, cls)
    if not b:
        print(f"readme03: no block for {cls}"); sys.exit(1)
    m = re.search(r"ctx#\d+ NEW · beans (\d+) · TiffinBox's \(com\.tiffinbox\) (\d+)", b)
    if not m:
        root = re.findall(r"^      Caused by: (.*)$", b, re.M)
        cl = re.search(r"^    (org\.testcontainers\.\S+: .*)$", b, re.M)
        r = root[-1] if root else (cl.group(1) if cl else "no cause found")
        r = re.sub(r": expected at least 1 bean.*$", "", r)
        return f"| {label} | refused: `{r}` |||||||"
    im = re.search(r"imports in its key: (\d+)( = \d+ auto-configurations \+ \d+ TiffinBox classes the test @Imports \([^)]*\))?", b)
    co = re.search(r"conditions: positive (\d+) · negative (\d+)", b)
    ce = re.search(r"cells: (.*)$", b, re.M).group(1)
    cell = dict(re.findall(r"(\w+)=(\S+)", ce))
    ws = re.search(r"webServer=(\S+)", ce).group(1)
    h = HEAD[cls]
    hv = f"{h} {cell[h]}" if h else "—"
    if cls in ("TiffinBoxWebTest", "ProbeWebMvcBareTest"):
        hv += f", SecurityFilterChain {cell['SecurityFilterChain']}"
    px = re.search(r"not in that count .*?: (\d+) bean", b)
    tb = m.group(2) + (f" (+{px.group(1)} proxy of a TiffinBox interface, not counted)" if px else "")
    imp = im.group(1) + (" (" + re.sub(r" the test @Imports \(.*\)", " @Imported", im.group(2)[3:]) + ")" if im.group(2) else "")
    return f"| {label} | {m.group(1)} | {tb} | {imp} | {co.group(1)} / {co.group(2)} | {cell['DataSource']} | {cell['CacheManager']} | {ws} | {hv} |"

core = cap["core"]
web = core[core.index("== WEB run"):core.index("== CLIENT run")]
cli = core[core.index("== CLIENT run"):core.index("== S11.21 bean check")]
T1 = [("`@SpringBootTest` MOCK — reference (harness probe `ProbeEnvMockTest`)", web, "ProbeEnvMockTest"),
      ("`@SpringBootTest` RANDOM_PORT — reference (the tree's own `FeedTest`)", web, "FeedTest"),
      ("`@WebMvcTest` BARE from `WebSlice` (`ProbeWebMvcBareTest`)", web, "ProbeWebMvcBareTest"),
      ("`@WebMvcTest` — **the tree's own** `TiffinBoxWebTest` (five `@MockitoBean`s, `@WithMockUser`)", web, "TiffinBoxWebTest"),
      ("`@DataJpaTest` from `DataSlice`", web, "ProbeDataJpaTest"), ("`@DataJdbcTest` from `JdbcSlice`", web, "ProbeDataJdbcTest"),
      ("`@JsonTest` from `WebSlice`", web, "ProbeJsonTest"), ("`@RestClientTest` (tiffinbox-client, ApiApi)", cli, "ProbeRestClientTest"),
      ("`@DataRedisTest` from `RedisSlice`, NO Redis", web, "ProbeDataRedisTest"),
      ("`@DataMongoTest` BARE from `MongoSlice`, no container", web, "ProbeDataMongoTest"),
      ("`@DataElasticsearchTest` BARE from `ElasticsearchSlice`, no container", web, "ProbeDataElasticsearchTest")]
HDR = "| row | beans | TiffinBox's | imports in its key | conditions + / − | DataSource | CacheManager | web server | headline bean(s) |\n|---|---|---|---|---|---|---|---|---|"
vals = {"table1": HDR + "\n" + "\n".join(row(t, l, c) for l, t, c in T1)}
if "b2" in cap:
    b2 = cap["b2"]
    T2 = [("`RedisDatastoreIT` (`@DataRedisTest` + its `@Import`s, profile dev, Redis container)", "RedisDatastoreIT"),
          ("`MongoDatastoreIT` (`@DataMongoTest` + `@Import(Menus.class)`, profile dev, MongoDB container)", "MongoDatastoreIT"),
          ("`ElasticsearchIT` (`@DataElasticsearchTest`, profile dev, Elasticsearch container)", "ElasticsearchIT")]
    vals["table2"] = HDR + "\n" + "\n".join(row(b2, l, c) for l, c in T2)
    m = re.search(r"^  maven exit \d+ · (Testcontainers sessions seen .*)$", b2, re.M)
    pm = re.search(r"^  (containers with Ports .*)$", b2, re.M)
    vals["b2_containers"] = (m.group(1) + " · " + pm.group(1)) if m and pm else "?"
    vals["b2_state"] = "MEASURED (containers on, labelled)"
else:
    vals["table2"] = "**NOT MEASURED on this tree** (the b2 part was not run 3× md5-equal inside the lane's gate) — no slide and no spoken word carries 56 / 53 / 54."
    vals["b2_containers"] = "not run"; vals["b2_state"] = "NOT MEASURED on this tree"
V = {
 "hash_after": ("tree", r"\.\./c11-unit02/after ([0-9a-f]{32}) · \.\./c11-tiffinbox \1$"), "tiffin_eq": ("tree", r"byte for byte \(target/ excluded\): (yes|no)$"),
 "git_tree": ("tree", r"HEAD:c11-tiffinbox ([0-9a-f]{40}) · HEAD:c11-unit02/after \1$"), "harness_in_anchor": ("tree", r"CustomerJsonTest\*\): (\d+)$"),
 "argline": ("core", r"contained in the fork's JVM arguments as one run: (yes|NO) \(S11\.20\)"),
 "census_def": ("core", r"^  (census definition .*)$"),
 "redis_listen": ("core", r"listeners on 22129 before the call \(lsof\): (\d+)"),
 "redis_threw": ("core", r"U03 REDIS first call threw (\S+: .*)$"),
 "json_read": ("core", r"U03 JSON read (.*)$"), "json_wrote": ("core", r"U03 JSON wrote (.*)$"), "json_rt": ("core", r"U03 JSON round trip: (.*)$"),
 "rc_line": ("core", r"U03 RESTCLIENT (.*)$"),
 "bean_check": ("core", r"^  (FeedTest · \(\d+, \d+\) · \(\d+, \d+\) · \w+)$"),
 "yaml_excl": ("core", r"application\.yaml \(main, read by every slice above\): (.*)$"),
 "dev_excl": ("core", r"application-dev\.yaml \(the profile the tree's own ITs carry\): (.*)$"),
 "twt_src": ("core", r"TiffinBoxWebTest\.java: (.*)$"),
 "web_imports_same": ("core", r"(?s)TiffinBoxWebTest \(the tree's own test\).*?the files' entries, distinct \(an 'optional:' prefix read off\): (\d+ · the key's auto-configurations \d+ · the same set: \w+)"),
 "web_files": ("core", r"(?s)TiffinBoxWebTest \(the tree's own test\).*?(AutoConfigureMockMvc: [^\n]*)"),
 "ex_sentence": ("exercise", r'^the solution, in one sentence: "(.*)"$'),
 "ex_broken": ("exercise", r"^broken: rc \d+ · .* · (FAIL: .*)$"), "ex_solution": ("exercise", r"^solution: rc 0 · .* · (PASS: .*)$"),
 "ex_short": ("exercise", r"^near-miss-short-token: rc \d+ · .* · (FAIL: .*)$"), "ex_nort": ("exercise", r"^near-miss-no-round-trip: rc \d+ · .* · (FAIL: REFUSED: .*)$"),
 "c6_94": ("stale", r'Course 6 U28 :94, .*?: "([^"]+)"$'),
}
for k, (c, rx) in V.items():
    m = re.search(rx, cap[c], re.M)
    if not m:
        print(f"readme03: {k}: not found in {c}"); sys.exit(1)
    vals[k] = m.group(1)
vals["ex_words"] = str(len(vals["ex_sentence"].split()))
moved = [l.strip() for l in cap["stale"].splitlines() if l.strip().startswith("@") or l.strip().startswith("the Redis stand-in")]
vals["moved"] = "\n".join("- " + l for l in moved)
for k, v in md5.items(): vals["md5_" + k] = v
vals["md5_b2_or_not"] = f"b2 `{md5['b2']}` · " if "b2" in md5 else ""
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
miss = sorted(set(re.findall(r"\{\{(\w+)\}\}", t)) - set(vals))
if miss: print("readme03: template names with no value:", miss); sys.exit(1)
out = re.sub(r"\{\{(\w+)\}\}", lambda m: vals[m.group(1)], t)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("README.md written:", hashlib.md5(out.encode()).hexdigest(), "·", len(out.splitlines()), "lines")
