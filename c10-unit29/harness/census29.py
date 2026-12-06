"""census29.py — ev29 BLOCK (1): every route source of one TiffinBox start, read off /actuator/mappings, reconciled with Spring MVC's TRACE lines.
usage:
  census29.py rows MAPPINGS.json JVM.log OUT.tsv   prints the totals, every row sorted, the TRACE reconciliation; writes the GET rows to ask (OUT.tsv)
  census29.py s1 MAPPINGS.json                     S1's own count (chk01.py's rows_of, copied verbatim in shape): rows / with a handler / resource
  census29.py table ASKED.tsv                      the asked table -> the census sentence and U35's number, derived (never typed)
"""
import json, re, sys
from collections import Counter

def ctl_of(hm):
    return hm["className"].split(".")[-1].split("$")[0] if hm else None

def rows(path):
    d = json.load(open(path)); out = []
    for cname, c in d["contexts"].items():
        m = c["mappings"]
        for ds, lst in (m.get("dispatcherServlets") or {}).items():
            for r in lst:
                det = r.get("details") or {}; hm = det.get("handlerMethod"); rc = det.get("requestMappingConditions") or {}
                kind = "handler" if hm else "resource/other"
                meths = ",".join(rc.get("methods") or []) or "*"
                prod = ",".join(x["mediaType"] for x in rc.get("produces") or [])
                cons = ",".join(x["mediaType"] for x in rc.get("consumes") or [])
                pats = rc.get("patterns") or [r.get("predicate", "?")]
                h = f"{ctl_of(hm)}.{hm['name']}" if hm else r.get("handler", "?")[:90]
                for p in pats:
                    out.append(("dispatcher:" + ds, kind, meths, p, prod, cons, h))
        for s in (m.get("servlets") or []):
            for p in s.get("mappings") or []:
                out.append(("servlet", s.get("name", "?"), "*", p, "", "", s.get("className", "?").split(".")[-1]))
        for f in (m.get("servletFilters") or []):
            out.append(("filter", f.get("name", "?"), "*", ",".join(f.get("urlPatternMappings") or []) or ",".join(f.get("servletNameMappings") or []), "", "", f.get("className", "?").split(".")[-1]))
    return sorted(set(out))

def trace(log):
    s = open(log).read(); out = set()
    for m, paths in re.findall(r"\{((?:GET|POST|PUT|PATCH|DELETE|HEAD)(?:, ?(?:GET|POST|PUT|PATCH|DELETE|HEAD))*) \[([^\]]+)\]", s):
        for p in paths.split(", "):
            out.add((",".join(x.strip() for x in m.split(",")), p.strip()))
    return out

def cmd_rows(mp, log, outp):
    rs = rows(mp); disp = [r for r in rs if r[0].startswith("dispatcher:")]
    hnd = [r for r in disp if r[1] == "handler"]; res = [r for r in disp if r[1] != "handler"]
    sv = [r for r in rs if r[0] == "servlet"]; fl = [r for r in rs if r[0] == "filter"]
    print(f"route sources: dispatcher-servlet rows {len(disp)} (handler-method rows {len(hnd)} · resource / other rows {len(res)}) · servlets {len(sv)} · servlet filters {len(fl)}")
    print("every row (source | kind | methods | pattern | produces | consumes | handler), sorted:")
    for r in rs:
        print("  " + " | ".join(x if x else "-" for x in r))
    tr = trace(log)
    print(f"TRACE rows (method set, path) read off RequestMappingHandlerMapping in the same JVM's log: {len(tr)}")
    keyed = Counter((r[2], r[3]) for r in hnd)
    in_tr = [k for k in keyed if k in tr]; not_tr = sorted(k for k in keyed if k not in tr); tr_not = sorted(k for k in tr if k not in keyed)
    print(f"handler-method rows: {len(hnd)} = distinct (methods, path) {len(keyed)} + produces/consumes variants {len(hnd) - len(keyed)}")
    for k, n in sorted(keyed.items()):
        if n > 1:
            print(f"  variants: {k[0]} {k[1]} x{n}: " + " ; ".join(f"produces {r[4] or '-'} consumes {r[5] or '-'} -> {r[6]}" for r in hnd if (r[2], r[3]) == k))
    print(f"distinct handler (methods, path) in the TRACE set: {len(in_tr)} · not in the TRACE set: {len(not_tr)} · TRACE rows with no mapping row: {len(tr_not)}")
    for k in not_tr:
        print(f"  not in TRACE: {k[0]} {k[1]} -> " + ", ".join(sorted({r[6] for r in hnd if (r[2], r[3]) == k})))
    for k in tr_not:
        print(f"  TRACE only: {k[0]} {k[1]}")
    ask = sorted({(r[3], r[1], r[6].split(".")[0] if r[1] == "handler" else r[6][:40]) for r in disp if ("GET" in r[2].split(",") or r[2] == "*")})
    with open(outp, "w") as f:
        for p, kind, h in ask:
            f.write(f"{p}\t{kind}\t{h}\n")
    print(f"GET-answering dispatcher rows to ask (distinct path; methods GET or any): {len(ask)}")

def cmd_s1(mp):
    # chk01.py rows_of / routes (c10-unit01/harness/chk01.py:40-53), the same counting: one row per (handler or resource row) x pattern
    d = json.load(open(mp)); out = []
    for c in d["contexts"].values():
        for r in c["mappings"]["dispatcherServlets"].get("dispatcherServlet", []):
            det = r.get("details") or {}; hm = det.get("handlerMethod"); rc = det.get("requestMappingConditions") or {}
            ctl = hm["className"].split(".")[-1].split("$")[0] if hm else "(resource/other)"
            for p in rc.get("patterns") or [r.get("predicate", "?")]:
                out.append((ctl, ",".join(rc.get("methods") or ["*"]), p, (hm or {}).get("name", ""), ",".join(x["mediaType"] for x in rc.get("consumes") or [])))
    by = Counter(r[0] for r in out)
    print(f"S1's count over this mappings read: mapping rows (the dispatcher servlet): {len(out)} · with a handler method {sum(1 for r in out if r[0] != '(resource/other)')} · resource rows {by['(resource/other)']}")
    print("by controller: " + " · ".join(f"{k} {v}" for k, v in sorted(by.items())))
    for r in sorted(out, key=lambda r: (r[0], r[2], r[1], r[3], r[4])):
        print(f"  S1-form row: {r[0]} | {r[1]} | {r[2]} | {r[3] or '-'} | {r[4] or '-'}")

def s1rows(path):
    d = json.load(open(path)); out = []
    for c in d["contexts"].values():
        for r in c["mappings"]["dispatcherServlets"].get("dispatcherServlet", []):
            det = r.get("details") or {}; hm = det.get("handlerMethod"); rc = det.get("requestMappingConditions") or {}
            ctl = hm["className"].split(".")[-1].split("$")[0] if hm else "(resource/other)"
            for p in rc.get("patterns") or [r.get("predicate", "?")]:
                out.append((ctl, ",".join(rc.get("methods") or ["*"]), p, (hm or {}).get("name", ""), ",".join(x["mediaType"] for x in rc.get("consumes") or []),
                            ",".join(x["mediaType"] for x in rc.get("produces") or [])))
    return Counter(out)

def cmd_s1diff(old, new):
    a, b = s1rows(old), s1rows(new)
    print(f"S1's tree (c10-unit01/after -> c10-unit02/before), its own mappings read: rows {sum(a.values())} · with a handler {sum(v for k, v in a.items() if k[0] != '(resource/other)')} · resource {sum(v for k, v in a.items() if k[0] == '(resource/other)')}")
    print(f"the anchor's mappings read: rows {sum(b.values())} · with a handler {sum(v for k, v in b.items() if k[0] != '(resource/other)')} · resource {sum(v for k, v in b.items() if k[0] == '(resource/other)')}")
    same = sum((a & b).values()); print(f"rows equal field for field (controller, methods, pattern, method name, consumes, produces): {same}")
    for k in sorted((a - b).elements()): print(f"  only in S1's read: {k[1]} {k[2]} -> {k[0]}.{k[3] or '-'} consumes {k[4] or '-'} produces {k[5] or '-'}")
    for k in sorted((b - a).elements()): print(f"  only in the anchor's read (added since S1): {k[1]} {k[2]} -> {k[0]}.{k[3] or '-'} consumes {k[4] or '-'} produces {k[5] or '-'}")

def cmd_table(asked):
    t = [l.rstrip("\n").split("\t") for l in open(asked) if l.strip()]
    # columns: path asked kind handler ravi asha asha2f
    # columns: 0 path · 1 kind · 2 handler · 3 Ravi · 4 Asha (password) · 5 Asha (two factors)
    n = len(t); refuse = [r for r in t if r[3] in ("401", "403") and r[3] != r[4]]
    same = [r for r in t if r[3] == r[4]]
    print(f"GET-answering rows asked: {n} · Ravi's status = Asha's (password): {len(same)} · Ravi refused (401/403) where Asha (password) is not: {len(refuse)}")
    for r in refuse:
        print(f"  refuses Ravi, not Asha (password): {r[0]} ({r[1]}, {r[2]}): Ravi {r[3]} · Asha {r[4]} · Asha two factors {r[5]}")
    hrows = [r for r in t if r[1] == "handler"]; hsame = [r for r in hrows if r[3] == r[4]]
    nonact = [r for r in hrows if not r[0].startswith("/actuator") and r[0] != "/error"]
    print(f"Spring MVC's own GET handler rows (not /actuator, not /error): {len(nonact)} · distinct paths {len({r[0] for r in nonact})} · Ravi refused {len({r[0] for r in nonact if r[3] in ('401','403')})} paths: {', '.join(sorted({r[0] for r in nonact if r[3] in ('401','403')}))} · Ravi = Asha (password) {len({r[0] for r in nonact if r[3] == r[4]})} paths")
    act = [r for r in hrows if r[0].startswith("/actuator")]
    print(f"Actuator's GET rows: {len(act)} · " + " · ".join(f"{r[0]} Ravi {r[3]} / Asha {r[4]} / two factors {r[5]}" for r in act))
    res = [r for r in t if r[1] != "handler"]
    print(f"resource-handler rows: {len(res)} · Ravi = Asha (password) on all: {all(r[3] == r[4] for r in res)} · statuses (Ravi): {sorted({r[3] for r in res})}")
    print(f"handler-method rows only: {len(hrows)} · Ravi = Asha (password): {len(hsame)} · of them outside /actuator: {sum(1 for r in hsame if not r[0].startswith('/actuator'))}")

if __name__ == "__main__":
    a = sys.argv[1:]
    {"rows": lambda: cmd_rows(a[1], a[2], a[3]), "s1": lambda: cmd_s1(a[1]), "table": lambda: cmd_table(a[1]), "s1diff": lambda: cmd_s1diff(a[1], a[2])}[a[0]]()
