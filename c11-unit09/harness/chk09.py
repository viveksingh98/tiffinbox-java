#!/usr/bin/env python3
"""chk09.py UNITDIR — Course 11 unit 09's checker (chk11's form). Each check reads the shipped captures (.r-*.out, README.md, say09.tsv)
and is run TWICE: on the real text (must be green) and on its own PLANT - the same text with one thing changed the way a wrong run would
change it (must be red). A check that cannot fail, or cannot tell its plant from the real thing, fails this checker. Exit 0 only if every
check is green on the real text AND red on its plant. Reads values off the lines (classes, jars, beans, causes, counts), never a verdict
word alone (the exercise's SOLVED is re-derived from the fields printed beside it)."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
REAL = {k: rd(f".r-{k}.out") for k in ("tree", "census", "names", "exercise", "stale", "scan")}
REAL["readme"] = rd("README.md"); REAL["say"] = rd("harness/say09.tsv")
TAG = "c11u09-cache:ev09"
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else None
def sub(T, k, a, b, n=1):
    assert a in T[k], f"plant anchor not found: {a[:60]}"
    T = dict(T); T[k] = T[k].replace(a, b, n); return T
def basic(t):                  # maven ran, nothing downloaded, nothing pulled, the EVENTS line present (S11.29)
    return re.search(r"^ *maven exit \d+ · Downloading from 0 · image pulls 0$", t, re.M) is not None and re.search(r"^ *EVENTS create \d+ ", t, re.M) is not None
def cls(t, name):              # Surefire's XML line for one class: (tests, failures, errors) or None
    m = re.search(rf"^ *CLASS {re.escape(name)} tests (\d+) failures (\d+) errors (\d+) skipped \d+$", t, re.M)
    return tuple(int(x) for x in m.groups()) if m else None
def kline(t, c):               # the census's container line of one test class
    return g(rf"^ *EV09K {re.escape(c)} field \w+ · ([^\n]*)$", t)
def dline(t, c):
    return g(rf"^ *EV09D {re.escape(c)} connectionDetails ([^\n]*)$", t)
def nline(t, v):
    return g(rf"^ *EV09N \[{re.escape(v)}\] ([^\n]*)$", t)

def c_tree(T):
    t = T["tree"]
    return ("pin c11-unit08/after: re-derived equal: yes" in t and re.search(r"pin plant 1 [^\n]*pins not equal 0 → stays green$", t, re.M)
            and re.search(r"pin plant 2 [^\n]*pins not equal [1-9]\d* → RED$", t, re.M) is not None
            and (g(r"^git tree id at HEAD:c11-unit08/after: ([0-9a-f]{40})", t) or "").startswith("975f084b")
            and g(r"CacheNameExerciseIT\): (\d+)$", t) == "0" and "0 of before/ after/ present" in t
            and "HEAD:c11-tiffinbox" not in t)
def c_tag(T):
    t = T["tree"]
    return re.search(rf"^the local tag {re.escape(TAG)}: image id [0-9a-f]{{12}} · the digest's image id [0-9a-f]{{12}} · the same image: yes · its repository names redis: 0$", t, re.M) is not None
WANT_K = {
    "RedisDatastoreIT": ("org.testcontainers.containers.GenericContainer", "testcontainers-2.0.5.jar (the core jar)", "redis@sha256:", "HostPortWaitStrategy["),
    "SessionsEverywhereIT": ("org.testcontainers.containers.GenericContainer", "testcontainers-2.0.5.jar (the core jar)", "redis@sha256:", "HostPortWaitStrategy["),
    "MongoDatastoreIT": ("org.testcontainers.mongodb.MongoDBContainer", "testcontainers-mongodb-2.0.5.jar (a module jar)", "mongo@sha256:", "HostPortWaitStrategy["),
    "ElasticsearchIT": ("org.testcontainers.elasticsearch.ElasticsearchContainer", "testcontainers-elasticsearch-2.0.5.jar (a module jar)", "docker.elastic.co/elasticsearch/elasticsearch@sha256:", "LogMessageWaitStrategy["),
}
WANT_D = {"RedisDatastoreIT": ["RedisContainerConnectionDetails [DataRedisConnectionDetails]"],
          "SessionsEverywhereIT": ["RedisContainerConnectionDetails [DataRedisConnectionDetails]", "PropertiesJdbcConnectionDetails [JdbcConnectionDetails]"],
          "MongoDatastoreIT": ["MongoContainerConnectionDetails [MongoConnectionDetails]"],
          "ElasticsearchIT": ["ElasticsearchContainerConnectionDetails [ElasticsearchConnectionDetails]"]}
TESTS = {"RedisDatastoreIT": 3, "SessionsEverywhereIT": 1, "MongoDatastoreIT": 4, "ElasticsearchIT": 2}
def c_m1(T):                   # M1: per test class, the container class, the jar it came from (module or core), the details bean(s), green
    t = T["census"]
    if not basic(t): return False
    for c, (k, jar, img, _) in WANT_K.items():
        l = kline(t, c)
        if l is None or not l.startswith(f"class {k} · loaded from {jar} · image {img}"): return False
    for c, ds in WANT_D.items():
        l = dline(t, c)
        if l is None or not all(d in l for d in ds): return False
        n = int(l.split(" ")[0]); exp = 3 if c == "SessionsEverywhereIT" else 1
        if n != exp: return False
    for c, n in TESTS.items():
        if cls(t, f"com.tiffinbox.web.{c}") != (n, 0, 0): return False
    return re.search(r"^ *EVENTS create 4 · start 4 · destroy 4 · by image \(create\): elasticsearch 1; mongo 1; redis 2; $", t, re.M) is not None
def c_wait(T):                 # readiness, read off each container: Elasticsearch a log line saying started; Mongo and Redis the port
    t = T["census"]
    for c, (_, _, _, w) in WANT_K.items():
        l = kline(t, c)
        if l is None or (" · waits for " + w) not in l: return False
    es = kline(t, "ElasticsearchIT")
    return "started" in es.split(" · waits for ")[1]
def c_names3(T):
    return re.search(r"^NAMES runs 3 · the masked bodies identical in all 3: yes$", T["names"], re.M) is not None and basic(T["names"])
def c_n1(T):                   # N1: the name off -> green (Redis answered through the container's bean); the plant red with its cause; near miss green
    t = T["names"]
    ok = all(cls(t, f"ev09h.{c}") == (1, 0, 0) for c in ("N1ShippedIT", "N1NoNameIT", "N1NoSubstituteIT", "N1TagNamedIT"))
    for v, img in (("shipped", "redis@sha256:"), ("noname", "redis@sha256:"), ("nosubstitute", "redis@sha256:"), ("tagnamed", TAG)):
        l = nline(t, v)
        if l is None or not l.startswith("image " + img) or "connectionDetails {redisContainerConnectionDetailsForTest=RedisContainerConnectionDetails}" not in l \
           or not re.search(r"the service that answered: Redis \d+\.\d+\.\d+ · value read back Ravi$", l): return False
    return (ok and cls(t, "ev09h.N1TagNoNameIT") == (1, 0, 1) and nline(t, "tagnoname") is None
            and re.search(r"^ *CAUSE ev09h\.N1TagNoNameIT: org\.springframework\.boot\.autoconfigure\.service\.connection\.ConnectionDetailsNotFoundException: No ConnectionDetails found for source '@ServiceConnection source for N1TagNoNameIT\.redis'$", t, re.M) is not None
            and g(r"^ *EV09K ev09h\.N1TagNoNameIT field redis · class org\.testcontainers\.containers\.GenericContainer · [^\n]* · image (\S+) ", t) == TAG)
def c_r(T):                    # readiness plant: no exposed port (binding kept) green; no port at all -> red, the port not mapped
    t = T["names"]
    return (cls(t, "ev09h.R1NoExposedIT") == (1, 0, 0) and cls(t, "ev09h.R2NoPortIT") == (1, 0, 1)
            and re.search(r"^ *CAUSE ev09h\.R2NoPortIT: java\.lang\.IllegalArgumentException: Requested port \(6379\) is not mapped$", t, re.M) is not None
            and "exposed [] ·" in (g(r"^ *EV09K ev09h\.R2NoPortIT field redis · ([^\n]*)$", t) or ""))
def c_ex(T):                   # the exercise: SOLVED re-derived from the fields; the word count; every refused answer refused
    t = T["exercise"]
    v = dict(re.findall(r"^([a-z-]+): file [^\n]* -> (SOLVED|NOT SOLVED)", t, re.M))
    lines = dict(re.findall(r"^([a-z-]+): (file [^\n]*)$", t, re.M))
    if v != {"broken": "NOT SOLVED", "solution": "SOLVED", "alt-case": "SOLVED", "near-miss-image": "NOT SOLVED", "near-miss-removed": "NOT SOLVED"}: return False
    rx = (r"result green · image " + re.escape(TAG) + r" · connectionDetails redisContainerConnectionDetailsForTest=RedisContainerConnectionDetails"
          r" · answered Redis \d+\.\d+\.\d+ · value Ravi -> ")
    if any((re.search(rx, lines[a]) is not None) != (v[a] == "SOLVED") for a in v): return False
    return (g(r"^EXERCISE — exercise/check\.sh: \"[^\"]*\" \((\d+) words by wc -w\)", t) == "14"
            and re.search(r"^exercise run: maven exit \d+ · Downloading from 0 · image pulls 0 · EVENTS create 5 ", t, re.M) is not None
            and "ConnectionDetailsNotFoundException" in lines["broken"])
DUR = [r"Time elapsed", r"\b\d+(\.\d+)? ?(ms|s|sec|secs|seconds?|minutes?|min)\b", r"(?i)\b(faster|slower|quicker|duration|took)\b", r"\bPT\d"]
def c_nodur(T):
    return not any(re.search(rx, T[k]) for rx in DUR for k in ("tree", "census", "names", "exercise", "stale"))
MASK_BAD = [r"(localhost|127\.0\.0\.1):\d", r"\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b", r"(?<!sha256:)\b[0-9a-f]{64}\b", r"SHAPE-FAIL", r"/tmp/c11u09\.", r"\bu09r[a-z0-9]{6}\b", r"@[0-9a-f]{7,8}\b"]
def c_masks(T):
    return not any(re.search(rx, T[k]) for rx in MASK_BAD for k in ("census", "names", "exercise", "readme"))
def c_noDl(T):
    ls = re.findall(r"maven exit \d+ · Downloading from (\d+) · image pulls (\d+)", T["census"] + T["names"] + T["exercise"])
    return len(ls) >= 3 and all(a == "0" and b == "0" for a, b in ls)
def c_scan(T):
    t = T["scan"]; pl = re.findall(r"^plant(\d+) -> exit (\d)", t, re.M)
    return (re.search(r"^files scanned: \d+ · CLEAN \(0 generated values", t.split("-- the scan's plants")[0], re.M) is not None and len(pl) == 11
            and all((e == "1") == (n != "0") for n, e in pl) and re.search(r"^  secrets09 exit 0$", t, re.M) is not None
            and re.search(r"^secrets gate pg-password PLANT [^\n]*-> REFUSED", t, re.M) is not None)
def c_stale(T):
    t = T["stale"]
    return (re.search(r"^  _briefs/UNIT-BRIEFS-S2-TESTCONTAINERS\.md: \d+", t, re.M) is not None
            and g(r"^STALE \(3\) [^\n]*\(count (\d+)\)$", t) == "2"
            and re.search(r"^STALE \(5\) [^\n]*: 0$", t, re.M) is not None
            and 'U15 "Spring Data Redis Repositories"' in t and 'U21 "Full-Text Search: The Analyzer Explained"' in t)
def say_rows(T):
    rows = [l.split("\t") for l in T["say"].splitlines()[1:] if l.strip()]
    return rows
def c_say(T):                  # every MAY line rests on capture lines that are there; every MAY NOT line has its refuting lines there
    rows = say_rows(T)
    if len([r for r in rows if r[0] == "MAY"]) < 5 or len([r for r in rows if r[0] == "MAY NOT"]) < 5: return False
    for kind, sent, cap, needles in rows:
        if kind not in ("MAY", "MAY NOT") or cap not in T: return False
        if not all(re.search(n, T[cap], re.M) for n in needles.split(" && ")): return False
    return True
def c_saydur(T):               # no MAY line carries a duration or a word the unit did not measure
    bad = [r"(?i)\bmodules? for redis\b", r"(?i)\bkafka\b", r"(?i)\blocalstack\b", r"(?i)\b(fast|slow|faster|slower|seconds?)\b", r"(?i)\balways\b", r"(?i)\bfour modules\b"]
    return all(not any(re.search(b, s) for b in bad) for k, s, _, _ in say_rows(T) if k == "MAY")
BADWORDS = [r"(?i)redis (is|runs on) a (testcontainers )?module", r"(?i)four modules", r"(?i)\balways\b"]
def c_readme(T):
    t = T["readme"]
    return ("## M1" in t and "## N1" in t and "## Readiness" in t and "## Exercise" in t and "## Notes for the script writer" in t
            and "| RedisDatastoreIT | `org.testcontainers.containers.GenericContainer` | core |" in t and "NOT MEASURED" in t
            and "DECISION U09" in t and not any(re.search(rx, l) for rx in BADWORDS for l in t.splitlines() if not l.startswith(("- **MAY NOT**", "- STALE ("))))
CHECKS = [
 ("tree (plant: the pinned tree re-derived not equal)", c_tree, lambda T: sub(T, "tree", "re-derived equal: yes", "re-derived equal: no")),
 ("tree (plant: the live anchor named in the capture)", c_tree, lambda T: dict(T, tree=T["tree"] + "HEAD:c11-tiffinbox 2b4c8f7e\n")),
 ("the local tag (plant: another image under the tag)", c_tag, lambda T: sub(T, "tree", "the same image: yes", "the same image: no")),
 ("M1 census (plant: Redis read as a module jar)", c_m1, lambda T: dict(T, census=re.sub(r"(EV09K RedisDatastoreIT [^\n]*)\(the core jar\)", r"\1(a module jar)", T["census"], count=1))),
 ("M1 census (plant: Mongo's details bean missing)", c_m1, lambda T: dict(T, census=re.sub(r"(EV09D MongoDatastoreIT connectionDetails )1 \{[^\n]*\}", r"\g<1>0 {}", T["census"], count=1))),
 ("M1 census (plant: the EVENTS line missing = void)", c_m1, lambda T: dict(T, census=re.sub(r"^ *EVENTS [^\n]*\n", "", T["census"], count=1, flags=re.M))),
 ("readiness read off each class (plant: Elasticsearch waits for the port)", c_wait, lambda T: dict(T, census=re.sub(r"(EV09K ElasticsearchIT [^\n]* waits for )LogMessageWaitStrategy\[", r"\1HostPortWaitStrategy[", T["census"], count=1))),
 ("N1 ×3 (plant: the runs not identical)", c_names3, lambda T: sub(T, "names", "NAMES runs 3 · the masked bodies identical in all 3: yes", "NAMES runs 3 · the masked bodies identical in all 3: no")),
 ("N1 (plant: the tagged image green without the name)", c_n1, lambda T: dict(T, names=re.sub(r"(CLASS ev09h\.N1TagNoNameIT tests 1 failures 0 errors )1", r"\g<1>0", T["names"], count=1))),
 ("N1 (plant: the near miss answered by the redis-named image)", c_n1, lambda T: dict(T, names=re.sub(r"(EV09N \[tagnamed\] image )c11u09-cache:ev09", r"\1redis@sha256:" + "0" * 64, T["names"], count=1))),
 ("readiness plant (plant: the cause line missing)", c_r, lambda T: dict(T, names=re.sub(r"^ *CAUSE ev09h\.R2NoPortIT: [^\n]*\n", "", T["names"], count=1, flags=re.M))),
 ("X1 exercise (plant: near-miss-image read as SOLVED)", c_ex, lambda T: dict(T, exercise=re.sub(r"^(near-miss-image: file [^\n]*) -> NOT SOLVED:[^\n]*$", r"\1 -> SOLVED", T["exercise"], count=1, flags=re.M))),
 ("X1 exercise (plant: the broken file read as SOLVED)", c_ex, lambda T: dict(T, exercise=re.sub(r"^(broken: file [^\n]*) -> NOT SOLVED:[^\n]*$", r"\1 -> SOLVED", T["exercise"], count=1, flags=re.M))),
 ("no duration (plant: a duration word)", c_nodur, lambda T: dict(T, names=T["names"] + "  Tests run: 1 -- Time elapsed: 0.5 s\n")),
 ("masks (plant: a raw port)", c_masks, lambda T: dict(T, names=T["names"] + "  EV09N [x] localhost:32768\n")),
 ("offline (plant: a download)", c_noDl, lambda T: sub(T, "names", "· Downloading from 0 ·", "· Downloading from 1 ·")),
 ("scan + secrets gates (plant: secrets exit 1)", c_scan, lambda T: sub(T, "scan", "  secrets09 exit 0", "  secrets09 exit 1")),
 ("stale readers (plant: Kafka named in a Java file)", c_stale, lambda T: dict(T, stale=re.sub(r"^(STALE \(5\) [^\n]*): 0$", r"\1: 1", T["stale"], count=1, flags=re.M))),
 ("say09.tsv bound to captures (plant: a MAY line whose capture line is not there)", c_say, lambda T: dict(T, say=T["say"] + "MAY\tRedis answered in every run.\tnames\tEV09N \\[never\\] printed\n")),
 ("say09.tsv MAY words (plant: a MAY line saying always)", c_saydur, lambda T: dict(T, say=T["say"] + "MAY\tThe name is always found.\tnames\tNAMES runs 3\n")),
 ("README (plant: 'Redis is a module')", c_readme, lambda T: dict(T, readme=T["readme"] + "\nRedis is a Testcontainers module here.\n")),
]
bad = 0
for name, fn, plant in CHECKS:
    try: r = bool(fn(REAL))
    except Exception: r = False
    try: p = bool(fn(plant(REAL)))
    except Exception: p = True     # a plant that cannot be made cannot be told apart: the check fails
    good = r and not p; bad += not good
    print(f"{'OK  ' if good else 'FAIL'} {name}: real {'green' if r else 'RED'} · plant {'RED' if not p else 'green (cannot tell)'}")
print(f"chk09: {len(CHECKS) - bad}/{len(CHECKS)} checks green on the real text and red on their plant")
sys.exit(1 if bad else 0)
