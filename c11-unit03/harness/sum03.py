#!/usr/bin/env python3
"""sum03.py LOG REPORTS POM|- M2 — Course 11 unit 03: one census run, masked, for a hashed capture (unit 01's sum01.py cut to a slice table).
Reads the Maven log's CENSUS lines (harness/census/Census.java - its ONE census definition is printed first) and Surefire's XML / txt
reports; prints per test class, in run order: tests / failures / errors, the context (NEW / reused), beans, TiffinBox's beans (and their
types when 25 or fewer), the imports in the context's key, the condition report, mocks, the cells (DataSource, CacheManager, the slice's
headline beans, the web server, the context class), the DataSource's URL (the embedded name masked); then BLOCK item 3, the .imports reads:
per @AutoConfigure... annotation the slice carries, each jar that holds its META-INF/spring/<annotation>.imports file (from the fork's own
class loader), the file's entry count read with `unzip -p` on that jar in the run's seed clone, the union of the files, and the union set
against the set the KEY lists. A class that failed to load: its 'Caused by' lines (object ids masked). The harness's own output lines
("U03 ...") under their class. Never prints a pid, a port, a run-varying count."""
import glob, os, re, subprocess, sys
import xml.etree.ElementTree as E

log = open(sys.argv[1], encoding="utf-8", errors="replace").read()
rep, pomf, m2 = sys.argv[2], sys.argv[3], sys.argv[4]
L = log.splitlines()
print("census definition (harness/census/Census.java, one for every row): beans = getBeanDefinitionNames().length · TiffinBox's = bean "
      "definitions whose type is in com.tiffinbox (a JDK proxy of a com.tiffinbox interface printed apart, not counted) · imports in its key = the classes the ImportsContextCustomizer of the context's "
      "MergedContextConfiguration lists · conditions = ConditionEvaluationReport positive / negative / unconditional / exclusions · "
      "a cell = getBeanNamesForType(T, true, false).length, n/a = T not on the class path · web server = the context's getWebServer()")
fork = re.search(r"^CENSUS fork locale=(\S+) argLine=(.*)$", log, re.M)
if pomf != "-":
    pomarg = re.search(r"<argLine>(.*?)</argLine>", open(pomf, encoding="utf-8").read(), re.S).group(1).split()
    run = fork.group(2).split() if fork else []
    contains = any(run[i:i + len(pomarg)] == pomarg for i in range(len(run) - len(pomarg) + 1))
    print(f"fork: locale {fork.group(1) if fork else '?'} · the POM's argLine '{' '.join(pomarg)}' contained in the fork's JVM arguments as one run: {'yes' if contains else 'NO'} (S11.20)")
else:
    print(f"fork: locale {fork.group(1) if fork else '?'} · this module's POM sets no argLine")

order = []
for l in L:
    m = re.match(r"CENSUS before-class (\S+)$", l)
    if m and m.group(1) not in order:
        order.append(m.group(1))
jars = {}
for p in glob.glob(os.path.join(m2, "**", "*.jar"), recursive=True):
    jars.setdefault(os.path.basename(p), p)

def entries(jar, ann):
    p = jars.get(jar)
    if not p:
        return None
    r = subprocess.run(["unzip", "-p", p, f"META-INF/spring/{ann}.imports"], capture_output=True, text=True)
    if r.returncode != 0:
        return None
    return [x.strip() for x in r.stdout.splitlines() if x.strip() and not x.strip().startswith("#")]

U03 = {"JSON": "ProbeJsonTest", "REDIS": "ProbeDataRedisTest", "RESTCLIENT": "ProbeRestClientTest"}
first_of = {}
for k in order:
    s = k.rsplit(".", 1)[1]
    label = " (the tree's own test)" if k.startswith("com.tiffinbox") else " (harness probe)"
    x = os.path.join(rep, f"TEST-{k}.xml")
    if os.path.exists(x):
        r = E.parse(x).getroot()
        tr = f"tests {r.get('tests')} · failures {r.get('failures')} · errors {r.get('errors')} · skipped {r.get('skipped')}"
    else:
        tr = "no report"
    print(f"{s}{label}: {tr}")
    c = re.search(rf"^CENSUS class={re.escape(k)} (ctx#(\d+) (NEW|reused) beans=(\d+) tiffinbox=(\d+)|context=FAILED)", log, re.M)
    if c and c.group(2):
        cid, kind = c.group(2), c.group(3)
        print(f"  ctx#{cid} {kind} · beans {c.group(4)} · TiffinBox's (com.tiffinbox) {c.group(5)}" + ("" if kind == "NEW" else f" · the context {first_of.get(cid, '?')} loaded"))
        if kind == "NEW":
            first_of[cid] = s
            tt = re.search(rf"^CENSUS tiffinbox-types ctx#{cid} \[(.*)\]$", log, re.M)
            tl = [t.rsplit(".", 1)[-1] for t in tt.group(1).split(", ")] if tt and tt.group(1) else []
            print(f"  TiffinBox's types: " + (", ".join(tl) if len(tl) <= 25 else f"({len(tl)}: list not printed)"))
            px = re.search(rf"^CENSUS tiffinbox-proxies ctx#{cid} (\d+) \[(.*)\]$", log, re.M)
            if px and px.group(1) != "0":
                print(f"  not in that count (a JDK proxy's type is not in com.tiffinbox): {px.group(1)} bean(s) whose proxy implements a com.tiffinbox interface: {px.group(2)}")
            im = re.search(rf"^CENSUS imports ctx#{cid} count=(\d+)(?: \[(.*)\])?", log, re.M)
            keyset = set(im.group(2).split(", ")) if im and im.group(2) else set()
            own = sorted(x for x in keyset if x.startswith("com.tiffinbox."))
            acs = keyset - set(own)
            print(f"  imports in its key: {im.group(1) if im else '?'}" + (f" = {len(acs)} auto-configurations + {len(own)} TiffinBox classes the test @Imports ({', '.join(x.rsplit('.', 1)[-1] for x in own)})" if own else "")
                  + (f" [{', '.join(sorted(x.rsplit('.', 1)[-1] for x in acs))}]" if acs else ""))
            co = re.search(rf"^CENSUS conditions ctx#{cid} positive=(\d+) negative=(\d+) unconditional=(\d+) exclusions=(\d+)", log, re.M)
            print(f"  conditions: positive {co.group(1)} · negative {co.group(2)} · unconditional {co.group(3)} · exclusions {co.group(4)}" if co else "  conditions: ?")
            mk = re.search(rf"^CENSUS mocks ctx#{cid} (\d+) (\[.*\])$", log, re.M)
            print(f"  mocks {mk.group(1)} {mk.group(2)}" if mk else "  mocks ?")
            ce = re.search(rf"^CENSUS cells ctx#{cid} (.*)$", log, re.M)
            print(f"  cells: {ce.group(1)}" if ce else "  cells: ?")
            ds = re.search(rf"^CENSUS ds ctx#{cid} (.*)$", log, re.M)
            print(f"  DataSource: {ds.group(1) if ds else '?'}")
            aa = re.search(rf"^CENSUS ac-annotations ctx#{cid} (\d+) \[(.*)\]$", log, re.M)
            union = set()
            if aa and aa.group(2):
                print(f"  .imports reads (BLOCK item 3): the class carries {aa.group(1)} @AutoConfigure… annotations; per file, `unzip -p` on the jar the fork loaded it from (seed clone):")
                for a in aa.group(2).split(", "):
                    fl = re.search(rf"^CENSUS ac-file ctx#{cid} {re.escape(a)} \[(.*)\]$", log, re.M)
                    parts = []
                    for j in (fl.group(1).split(", ") if fl and fl.group(1) else []):
                        e = entries(j, a)
                        parts.append(f"{j} {len(e) if e is not None else '?'}")
                        union.update(x[len("optional:"):] if x.startswith("optional:") else x for x in (e or []))
                    print(f"    {a.rsplit('.', 1)[-1]}: " + ("; ".join(parts) if parts else "no .imports file on the class path"))
                if keyset:
                    ks = keyset - set(own)
                    print(f"    the files' entries, distinct (an 'optional:' prefix read off): {len(union)} · the key's auto-configurations {len(ks)} · the same set: {'yes' if union == ks else 'NO'}"
                          + ("" if union == ks else f" (in the files, not in the key: {sorted(union - ks)}; in the key, not in the files: {sorted(ks - union)})"))
    else:
        t = os.path.join(rep, f"{k}.txt")
        causes = []
        if os.path.exists(t):
            for l in open(t, encoding="utf-8", errors="replace"):
                if l.startswith("Caused by: "):
                    causes.append(re.sub(r"file \[[^\]]*/target/classes/", "file [<copy>/target/classes/", re.sub(r"sha256:[0-9a-f]{64}", "sha256:<digest>", re.sub(r"@[0-9a-f]{4,}", "@<id>", l.rstrip()))))
        print("  context: FAILED to load · " + (f"{len(causes)} 'Caused by' lines (the last is the root):" if causes else "no cause found"))
        for x in causes:
            print("    " + x)
    for p, cls in U03.items():
        if cls == s:
            for l in L:
                if l.startswith(f"U03 {p} "):
                    print("  " + l)
w = re.findall(r"^context cache: .*$", log, re.M)
if w:
    print("the witness's last line (unit 02's ContextCacheReport): " + w[-1])
