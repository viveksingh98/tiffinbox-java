#!/usr/bin/env python3
"""layers05.py LOG REPORTS [LABEL] — Course 11 unit 05, L1 / L2: the layers of one Surefire or Failsafe run, read off the census.
LOG = the Maven log carrying the census's lines (harness/census/Census.java = unit 03's, one census definition for every row);
REPORTS = that run's XML reports folder (TEST-*.xml). Every class in the reports gets exactly ONE layer, read off the context its census
line names — never off the class's name:
  no context      the class has a report but NO census line: no Spring test context was started for it (plain JUnit)
  full RANDOM_PORT  its context holds com.tiffinbox.web.TiffinBoxApp as a bean (the whole application) AND has a web server (getWebServer())
  full MOCK       its context holds com.tiffinbox.web.TiffinBoxApp as a bean, web server none
  slice           not the application; its key's ImportsContextCustomizer lists auto-configurations (count > 0); the slice's own
                  @AutoConfigure... annotations are printed beside it (web slice = MockMvc cell 1)
  minimal context not the application; no auto-configuration list in its key: the test's own configuration class only
A class in two layers, in none, or whose context FAILED: printed as STOP, exit 2. Exit 0 only if the layer sums equal the reports' totals.
PLANT=drop drops one census class line in memory (that class must fall to 'no context' and the no-context count move: a check reads it);
PLANT=dup gives one class a second census context of another layer (must STOP)."""
import glob, os, re, sys
import xml.etree.ElementTree as E

log = open(sys.argv[1], encoding="utf-8", errors="replace").read()
rep = sys.argv[2]
lab = sys.argv[3] if len(sys.argv) > 3 else ""
APP = "com.tiffinbox.web.TiffinBoxApp"
ORDER = ["no context", "minimal context", "slice", "full MOCK", "full RANDOM_PORT"]

reports = {}
for f in sorted(glob.glob(os.path.join(rep, "TEST-*.xml"))):
    r = E.parse(f).getroot()
    reports[r.get("name")] = (int(r.get("tests")), int(r.get("failures")) + int(r.get("errors")), int(r.get("skipped")))

cls = {}
for m in re.finditer(r"^CENSUS class=(\S+) (?:ctx#(\d+) (?:NEW|reused) beans=(\d+) tiffinbox=(\d+)|context=FAILED)", log, re.M):
    cls.setdefault(m.group(1), []).append(None if m.group(2) is None else int(m.group(2)))
ctx = {}
for m in re.finditer(r"^CENSUS class=\S+ ctx#(\d+) NEW beans=(\d+) tiffinbox=(\d+)", log, re.M):
    ctx[int(m.group(1))] = {"beans": int(m.group(2)), "tb": int(m.group(3))}
for m in re.finditer(r"^CENSUS tiffinbox-types ctx#(\d+) \[(.*)\]$", log, re.M):
    ctx[int(m.group(1))]["app"] = APP in [x.strip() for x in m.group(2).split(",")]
for m in re.finditer(r"^CENSUS imports ctx#(\d+) count=(\d+)", log, re.M):
    ctx[int(m.group(1))]["imports"] = int(m.group(2))
for m in re.finditer(r"^CENSUS ac-annotations ctx#(\d+) \d+ \[(.*)\]$", log, re.M):
    ctx[int(m.group(1))]["ac"] = [x.strip().rsplit(".", 1)[-1] for x in m.group(2).split(",") if x.strip()]
for m in re.finditer(r"^CENSUS cells ctx#(\d+) .*?MockMvc=(\d+) .*?webServer=(\S+)", log, re.M):
    ctx[int(m.group(1))]["mockmvc"] = int(m.group(2)); ctx[int(m.group(1))]["ws"] = m.group(3)

plant = os.environ.get("PLANT", "")
if plant == "drop":
    k = sorted(c for c in cls if c in reports)[0]; del cls[k]

def layer_of_ctx(i):
    c = ctx.get(i)
    if c is None or "app" not in c or "ws" not in c:
        return None
    if c["app"]:
        return "full RANDOM_PORT" if c["ws"] != "none" else "full MOCK"
    return "slice" if c.get("imports", 0) > 0 else "minimal context"

if plant == "dup":
    k = sorted(c for c in cls if c in reports)[0]
    mine = layer_of_ctx(cls[k][0])
    cls[k].append(next(i for i in sorted(ctx) if layer_of_ctx(i) != mine))

print(f"{lab}layer definition (one for every row): a class's layer = the layer of the context its census line names (harness/census/Census.java, "
      f"unit 03's); no census line = no context (plain JUnit); the context holds {APP} as a bean = the whole application: with a web server "
      f"(getWebServer() not null) = full RANDOM_PORT, without = full MOCK; not the application and its key lists auto-configurations "
      f"(ImportsContextCustomizer count > 0) = slice; not the application, no such list = minimal context (the test's own configuration class only). "
      f"Never read off the class's name.")
rows, stop = {}, []
for k in sorted(reports):
    ids = cls.get(k, [])
    if not ids:
        L = {"no context"}
    elif None in ids:
        stop.append(f"{k}: context FAILED"); continue
    else:
        L = {layer_of_ctx(i) for i in ids}
    if len(L) != 1 or None in L:
        stop.append(f"{k}: layers {sorted(str(x) for x in L)}"); continue
    rows[k] = (L.pop(), sorted(set(ids)))
for k in sorted(c for c in cls if c not in reports):
    stop.append(f"{k}: a census line but no report")
tt = sum(v[0] for v in reports.values())
print(f"{lab}the reports: {len(reports)} classes · {tt} tests · {sum(v[1] for v in reports.values())} failures+errors · {sum(v[2] for v in reports.values())} skipped")
print(f"{lab}per class (simple name · tests · context · beans / TiffinBox's · web server · layer):")
for k in sorted(rows, key=lambda x: (ORDER.index(rows[x][0]), x)):
    lay, ids = rows[k]
    if ids:
        c = ctx[ids[0]]
        print(f"{lab}  {k.rsplit('.', 1)[1]} · {reports[k][0]} · ctx#{ids[0]} · {c['beans']} / {c['tb']} · {c['ws']} · {lay}")
    else:
        print(f"{lab}  {k.rsplit('.', 1)[1]} · {reports[k][0]} · none · - · - · {lay}")
print(f"{lab}LAYERS (classes / tests · contexts · beans per context (distinct, ascending) · TiffinBox's · web server · the slice's @AutoConfigure... annotations):")
sc, st = 0, 0
for lay in ORDER:
    ks = [k for k in rows if rows[k][0] == lay]
    n = sum(reports[k][0] for k in ks); sc += len(ks); st += n
    ids = sorted({i for k in ks for i in rows[k][1]})
    beans = sorted({ctx[i]["beans"] for i in ids}); tbs = sorted({ctx[i]["tb"] for i in ids}); ws = sorted({ctx[i]["ws"] for i in ids})
    ac = sorted({a for i in ids for a in ctx[i].get("ac", [])}) if lay == "slice" else []
    print(f"{lab}  LAYER {lay}: {len(ks)} / {n} · contexts {len(ids)} · beans {' '.join(map(str, beans)) or '-'} · TiffinBox's {' '.join(map(str, tbs)) or '-'} · "
          f"web server {' '.join(ws) or 'none (no context)'}" + (f" · {' '.join(ac)}" if ac else ""))
print(f"{lab}SUM of the layers: {sc} classes / {st} tests · the reports' totals {len(reports)} / {tt} · {'EQUAL' if (sc, st) == (len(reports), tt) else 'DIFFER'}")
full = sum(reports[k][0] for k in rows if rows[k][0].startswith("full "))
none = sum(reports[k][0] for k in rows if rows[k][0] == "no context")
print(f"{lab}DERIVED tests that start the whole application (full MOCK + full RANDOM_PORT): {full} of {tt}")
print(f"{lab}DERIVED tests that start no context: {none} of {tt}")
print(f"{lab}DERIVED contexts the census numbered in this run: {len({i for k in rows for i in rows[k][1]})}")
for s in stop:
    print(f"{lab}STOP {s}")
sys.exit(2 if stop else (0 if (sc, st) == (len(reports), tt) else 1))
