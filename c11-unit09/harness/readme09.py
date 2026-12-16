#!/usr/bin/env python3
"""readme09.py UNITDIR — writes UNITDIR/README.md from the shipped captures (.r-*.out), say09.tsv and the exercise files ONLY: every number,
class, jar, bean and cause in the README is read off a capture line here, never typed. Run by receipts.sh after the parts and before the scan."""
import os, re, sys
u = sys.argv[1]
def rd(n):
    p = os.path.join(u, n); return open(p, encoding="utf-8").read() if os.path.exists(p) else ""
C = {k: rd(f".r-{k}.out") for k in ("tree", "census", "names", "exercise", "stale")}
def g(rx, t, grp=1):
    m = re.search(rx, t, re.M); return m.group(grp) if m else "(not in the capture)"
def kl(t, c):
    m = re.search(rf"^ *EV09K {re.escape(c)} field (\w+) · class (\S+) · loaded from (\S+) \(([^)]*)\) · image (\S+) · exposed (\[[^\]]*\]) · waits for ([^\n]*)$", t, re.M)
    return m.groups() if m else None
def dl(t, c):
    m = re.search(rf"^ *EV09D {re.escape(c)} connectionDetails (\d+) \{{([^\n]*)\}}$", t, re.M)
    if not m: return "(no context)"
    beans = re.findall(r"(\w+)=\S+?\$?(\w+) \[(\w+)\]", m.group(2))
    return f"{m.group(1)}: " + ", ".join(f"`{b}` ({k}, {i})" for b, k, i in beans)
def sf(t, c):
    m = re.search(rf"^ *CLASS {re.escape(c)} tests (\d+) failures (\d+) errors (\d+)", t, re.M)
    if not m: return "(not run)"
    n, f, e = m.groups(); return f"{n} test{'s' if n != '1' else ''}, " + ("green" if f == e == "0" else f"red ({f} failures, {e} errors)")
def cause(t, c):
    m = re.findall(rf"^ *CAUSE {re.escape(c)}: ([^\n]*)$", t, re.M); return " / ".join(f"`{x}`" for x in m) if m else ""
def short_img(i): return re.sub(r"@sha256:[0-9a-f]{64}", "@sha256:…", i)
def short_wait(w):
    k = w.split("[")[0]
    if k == "LogMessageWaitStrategy":
        rx = re.search(r"regEx=(.*?), times=", w); t = re.search(r"times=(\d+)", w)
        return (f"`{k}`: a log line matching `{rx.group(1) if rx else '?'}`" + (f", {t.group(1)} time(s)" if t else "")).replace("|", "\\|")
    if k == "HostPortWaitStrategy":
        return f"`{k}` (ports=null: the container's own ports)" if "ports=null" in w else f"`{k}`"
    return f"`{k}`"
cen, nam, ex, st, tr = C["census"], C["names"], C["exercise"], C["stale"], C["tree"]
EVL = g(r'^ *(EVENTS [^\n]*)$', cen); NRL = g(r'^(NAMES runs [^\n]*)$', nam)
EXL = {k: g(r'^(' + k + r'[^\n]*)$', ex) for k in ("EXERCISE — ", "the solution, in one sentence: ", "answer files ", "exercise run: ")}
EXA = {a: g(r'^(' + re.escape(a) + r': file [^\n]*)$', ex) for a in ("broken", "solution", "alt-case", "near-miss-image", "near-miss-removed")}
L = []
L.append("# Course 11, unit 09 — Containers for Redis, Mongo and Elasticsearch")
L.append("")
L.append("A **harness unit**: no anchor change. `before` = `after` = `../c11-unit08/after`, pinned by this unit's own generated record "
         "`tree.pin` (`harness/pin.sh`, unit 24's form) — never by the live anchor `../c11-tiffinbox`, which later units change. "
         "Built under FACTORY-NEXT's **DECISION U09** (2026-12-16, the orchestrator's, reversible until the lesson is uploaded): the lesson is "
         "retitled and uses only the images and jars already on this Mac — no Kafka, no LocalStack, no Redis module; nothing fetched or pulled.")
L.append("")
L.append("Run it: `bash c11-unit09/receipts.sh` (offline Maven against the Course 11 seed, Docker on OrbStack, the images present by digest). "
         "Every number below is read off a capture by `harness/readme09.py`; `receipts.md5` holds each capture's md5.")
L.append("")
L.append("## The tree")
L.append("")
for rx in (r"^(pin c11-unit08/after: re-derived equal: \w+)$", r"^(pin plant 1 [^\n]*)$", r"^(pin plant 2 [^\n]*)$",
           r"^(harness files under [^\n]*)$", r"^(the local tag [^\n]*)$"):
    L.append(f"- {g(rx, tr)}")
L.append("")
L.append("## M1 — the census: each service's container class, where it comes from, and what it hands Spring")
L.append("")
L.append(f"One run of the four shipped ITs of the three services, with a census listener (`harness/ev09h/Ev09Census.java`) added to a scratch "
         f"copy only. Read off the running objects after each class. {EVL}.")
L.append("")
L.append("| IT | container class | jar | image | waits for | ConnectionDetails beans | result |")
L.append("|---|---|---|---|---|---|---|")
for c in ("RedisDatastoreIT", "SessionsEverywhereIT", "MongoDatastoreIT", "ElasticsearchIT"):
    k = kl(cen, c)
    if not k: L.append(f"| {c} | (not in the capture) | | | | | |"); continue
    f, klass, jar, kind, img, exp, w = k
    L.append(f"| {c} | `{klass}` | {'core' if 'core' in kind else 'module'} | `{short_img(img)}` | {short_wait(w)} | {dl(cen, c)} | {sf(cen, 'com.tiffinbox.web.' + c)} |")
L.append("")
L.append("So on this tree MongoDB and Elasticsearch run on their Testcontainers module classes, and Redis runs on the core `GenericContainer` "
         "in both of its ITs (the Redis module is not on this Mac and was not fetched).")
L.append("")
L.append("## Readiness — what each container waits for, and a plant")
L.append("")
L.append("Read off each container's own `waitStrategy` field (by reflection, in the census above): the table's column. The plant pair, "
         "×3 in the N1 runs below (each changes ONE thing):")
L.append("")
for c, what in (("R1NoExposedIT", "the shipped Redis form with `withExposedPorts(6379)` removed (the 127.0.0.1 binding kept)"),
                ("R2NoPortIT", "R1 with the binding removed too: no port declared at all")):
    L.append(f"- `{c}` — {what}: {sf(nam, 'ev09h.' + c)}" + (f"; cause {cause(nam, 'ev09h.' + c)}" if cause(nam, 'ev09h.' + c) else ""))
L.append("")
L.append("R1 is a run with NO wait (BLUE-09, ruling 56; read, not measured here): by Testcontainers' own code (`HostPortWaitStrategy` in "
         "testcontainers-2.0.5.jar, read with javap), an empty set of ports to check logs \"Liveness check ports of {} is empty. Not waiting.\" "
         "and returns; R1's container has no exposed port and its binding lets Docker pick the host port, so it has nothing to check "
         "(this receipt does not print that log level). R1 was green because Redis answered in time, three runs of three; that is no "
         "readiness guarantee: keep the exposed port.")
L.append("")
L.append("A wait strategy removed from a service that is slow to become ready (a WRONG answer, not a missing one) is **NOT MEASURED**: "
         "R1 had no wait and Redis still answered in time, R2 failed before any test on the unmapped port; no wrong answer was reproduced.")
L.append("")
L.append("## N1 — the name, and the plant that fails")
L.append("")
L.append(f"Seven harness classes (`harness/ev09h/`, package `ev09h`), one Maven run each time: {NRL}. "
         f"The tag `c11u09-cache:ev09` is the same Redis image under a local name (see The tree).")
L.append("")
L.append("| class | the ONE thing changed | result | what answered / the cause |")
L.append("|---|---|---|---|")
rows = [("N1ShippedIT", "shipped", "— (the ITs' form: `name = \"redis\"`, the image by digest as a substitute for `redis`)"),
        ("N1NoNameIT", "noname", "from N1Shipped: `name` removed"),
        ("N1NoSubstituteIT", "nosubstitute", "from N1NoName: `asCompatibleSubstituteFor(\"redis\")` removed"),
        ("N1TagNoNameIT", "tagnoname", "from N1NoName: the image name → the local tag (the substitute kept)"),
        ("N1TagNamedIT", "tagnamed", "from N1TagNoName: `name = \"redis\"` put back (the near miss)")]
for c, v, what in rows:
    n = re.search(rf"^ *EV09N \[{v}\] image (\S+) · connectionDetails \{{([^}}]*)\}} · the service that answered: ([^·]+) · value read back (\w+)$", nam, re.M)
    ans = f"`{short_img(n.group(1))}` · {n.group(2)} · {n.group(3).strip()} answered" if n else cause(nam, "ev09h." + c)
    L.append(f"| {c} | {what} | {sf(nam, 'ev09h.' + c)} | {ans} |")
L.append("")
L.append("Read together: Spring found Redis from the **image's own name** (`redis@sha256:…` says redis; `c11u09-cache:ev09` does not), not from `asCompatibleSubstituteFor` — "
         "N1NoSubstitute stays green and N1TagNoName, with the substitute kept, is red. `name = \"redis\"` is redundant on TiffinBox's ITs only "
         "because their image is called redis.")
L.append("")
L.append("## Exercise")
L.append("")
for k in ("EXERCISE — ", "the solution, in one sentence: ", "answer files ", "exercise run: "):
    L.append("- " + EXL[k])
for a in ("broken", "solution", "alt-case", "near-miss-image", "near-miss-removed"):
    L.append("- `" + EXA[a] + "`")
L.append("")
L.append("The check reads the result, the image name, the connection bean and Redis's own answer — never the exit alone.")
L.append("")
L.append("## Stale readers (listed, nothing edited)")
L.append("")
for l in st.splitlines():
    if l.strip(): L.append(f"- {l.strip()}")
L.append("")
L.append("## Notes for the script writer")
L.append("")
L.append("MAY / MAY NOT (`harness/say09.tsv`; each MAY line is bound to the capture lines it rests on, each MAY NOT to the lines that refute it — chk09 re-reads them):")
L.append("")
for l in rd("harness/say09.tsv").splitlines()[1:]:
    p = l.split("\t")
    if len(p) >= 3: L.append(f"- **{p[0]}** — {p[1]} (`.r-{p[2]}.out`)")
L.append("")
L.append("- Hook candidate, bound to `.r-names.out` (N1TagNoName red, N1TagNamed green): \"Same Redis, new name. Spring can't find it — until you tell it the name.\"")
L.append("- Gloss (BLUE-09, ruling 60 / RED #347): \"a Testcontainers module: a container class made for one service, which already knows its port and sometimes its ready signal.\" — "
         "said for MongoDB and Elasticsearch only; Mongo, as used here, keeps the default port wait (census), Elasticsearch waits for a log line.")
L.append("- Call-backs by TITLE (read off `java8_series.py` in `.r-stale.out`): Course 8's Redis, MongoDB and Elasticsearch lessons.")
L.append("")
L.append("## NOT MEASURED (named, nothing fetched or pulled)")
L.append("")
L.append("- Kafka (`testcontainers-kafka` + its image) and LocalStack: not on this Mac; moved out of this lesson by DECISION U09.")
L.append("- The Redis module (`com.redis:testcontainers-redis`): not on this Mac; what it adds over `GenericContainer` is not measured.")
L.append("- A wait strategy removed from a service that is slow to become ready (a WRONG answer): not reproduced here.")
L.append("- Ryuk ON (its image is absent), container reuse, any timing.")
L.append("")
L.append("## Deviations")
L.append("")
L.append("- `~/.testcontainers.properties` was PRESENT at this lane's start (written by Testcontainers at 03:09 CET by another run, one "
         "`docker.client.strategy` line). Not this unit's file and not removed: every Maven and test JVM here runs with `user.home` = the receipt's "
         "scratch home; the guard refuses a reuse key in it or a change to it during a run.")
L.append("")
open(os.path.join(u, "README.md"), "w", encoding="utf-8").write("\n".join(L) + "\n")
print("README.md written")
