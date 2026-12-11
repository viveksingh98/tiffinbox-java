#!/usr/bin/env python3
"""sum01.py LOG REPORTS POM — Course 11 unit 01: one census run, masked, for a hashed capture. Reads the Maven log's CENSUS lines (the
harness census, harness/census/Census.java) and Surefire's XML / txt reports; prints per test class, in run order: tests and errors, the
context (NEW / reused, by the census's order of first appearance), beans, TiffinBox's beans, mocks, the context class, the web server, the
bind (matched to the fork's listeners BEFORE masking, in the census), the condition report, the filter beans by ONE named method, the
virtual threads at rest after the class, the outbound sampler's samples and non-loopback remote ends; a class that failed to load: the
exception's 'Caused by' lines (the context's own address masked). Never prints a pid, a port or a run-varying count."""
import glob, os, re, sys
import xml.etree.ElementTree as E

log = open(sys.argv[1], encoding="utf-8", errors="replace").read()
rep = sys.argv[2]
pom = open(sys.argv[3], encoding="utf-8").read()
L = log.splitlines()

fork = re.search(r"^CENSUS fork pid=<pid> locale=(\S+) .* argLine=(.*)$", log, re.M)
pomarg = re.search(r"<argLine>(.*?)</argLine>", pom, re.S).group(1).split()
run = fork.group(2).split() if fork else []
contains = any(run[i:i + len(pomarg)] == pomarg for i in range(len(run) - len(pomarg) + 1))
print(f"fork: locale {fork.group(1) if fork else '?'} · the POM's argLine '{' '.join(pomarg)}' contained in the fork's JVM arguments as one run: {'yes' if contains else 'NO'} (S11.20)")
cl = re.search(r"^CENSUS outbound-classifier (.*)$", log, re.M)
if cl:
    print(f"the sampler's loopback test on fixed strings: {cl.group(1)}")

order = []
for l in L:
    m = re.match(r"CENSUS before-class (\S+) ", l)
    if m and m.group(1) not in order:
        order.append(m.group(1))

def one(rx, default=None):
    m = re.search(rx, log, re.M)
    return m.group(1) if m else default

first_of = {}
for k in order:
    s = k.rsplit(".", 1)[1]
    x = os.path.join(rep, f"TEST-{k}.xml")
    if os.path.exists(x):
        r = E.parse(x).getroot()
        tr = f"tests {r.get('tests')} · failures {r.get('failures')} · errors {r.get('errors')} · skipped {r.get('skipped')}"
    else:
        tr = "no report"
    c = re.search(rf"^CENSUS class={re.escape(k)} (ctx#(\d+) (NEW|reused) beans=(\d+) tiffinbox=(\d+)|context=FAILED)", log, re.M)
    vt = one(rf"^CENSUS rest after {re.escape(k)} virtual=(\d+)$", "?")
    ob = re.search(rf"^CENSUS outbound class={re.escape(k)} samples=(\d+) \(fork so far (\d+)\) distinct non-loopback remote ends \(per pid, fork so far\)=(\d+)", log, re.M)
    obs = f"outbound sampler: {ob.group(1)} samples in this class ({ob.group(2)} in the fork so far), non-loopback remote ends in the fork so far {ob.group(3)}" if ob else "outbound sampler: off"
    print(f"{s}: {tr}")
    if c and c.group(2):
        cid, kind = c.group(2), c.group(3)
        print(f"  ctx#{cid} {kind} · beans {c.group(4)} · TiffinBox's (com.tiffinbox) {c.group(5)}" + ("" if kind == "NEW" else f" · the context {first_of.get(cid, '?')} loaded"))
        if kind == "NEW":
            first_of[cid] = s
            mk = re.search(rf"^CENSUS mocks ctx#{cid} (\d+) (\[.*\])$", log, re.M)
            web = re.search(rf"^CENSUS web ctx#{cid} filterBeans=(\d+) filterRegistrations=(\d+) securityFilterChains=(\d+) contextClass=(\S+)", log, re.M)
            fl = re.search(rf"^CENSUS filters ctx#{cid} (getBeanNamesForType\(Filter\.class, includeNonSingletons=true, allowEagerInit=false\))=(\d+) getBeanNamesForType\(Filter\.class, true, allowEagerInit=true\)=(\d+)", log, re.M)
            co = re.search(rf"^CENSUS conditions ctx#{cid} positive=(\d+) negative=(\d+) unconditional=(\d+) exclusions=(\d+)", log, re.M)
            ws = one(rf"^CENSUS webserver ctx#{cid} (.*)$", "?")
            bd = one(rf"^CENSUS bind ctx#{cid} (.*)$", "no web server: nothing to match")
            ls = one(rf"^CENSUS listen ctx#{cid} (\[.*\])$", "?")
            print(f"  mocks {mk.group(1)} {mk.group(2)}" if mk else "  mocks ?")
            print(f"  context class {web.group(4)} · web server: {ws}" if web else "  context class ?")
            print(f"  bind: {bd}")
            print(f"  the fork's listening sockets at this reading (lsof inside the fork, ports masked): {ls.count('<port>')}")
            if co:
                print(f"  condition report: positive {co.group(1)} · negative {co.group(2)} · unconditional {co.group(3)} · exclusions {co.group(4)}")
            if fl and web:
                print(f"  filters: {fl.group(1)} = {fl.group(2)} (eager, allowEagerInit=true: {fl.group(3)}) · FilterRegistrationBean beans {web.group(2)} · SecurityFilterChain beans {web.group(3)}")
    else:
        t = os.path.join(rep, f"{k}.txt")
        causes = []
        if os.path.exists(t):
            for l in open(t, encoding="utf-8", errors="replace"):
                if l.startswith("Caused by: "):
                    causes.append(re.sub(r"@[0-9a-f]{4,}", "@<id>", l.rstrip()))
        print("  context: FAILED to load · " + (f"{len(causes)} 'Caused by' lines:" if causes else "no cause found"))
        for x in causes:
            print("    " + x)
    print(f"  virtual threads at rest after the class (jcmd JSON dump of the fork): {vt} · {obs}")
w = re.findall(r"^context cache: .*$", log, re.M)
print("the witness's last line: " + (w[-1] if w else "none"))
newl = re.findall(r"^CENSUS outbound-new pid=\d+ (.*)$", log, re.M)
pids = set(re.findall(r"sampler-pid=(\d+)", log))
print(f"outbound: sampler pids {len(pids)} · non-loopback remote ends, deduplicated per pid: {len(newl)}" + (f" {sorted(newl)}" if newl else ""))
