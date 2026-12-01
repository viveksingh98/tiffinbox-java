#!/usr/bin/env python3
"""c10-unit04/harness/canon04.py — the course's harness, never TiffinBox's. The signed-in census's per-start bodies, made comparable BY SHAPE
(S10.25) without hiding a behavioural difference (LANE EV04-FINISH, 2026-12-01: these were the values that kept `asha` / `ravi` unequal):
  canon04.py json FILE     Actuator's JSON (/actuator, /actuator/mappings): member order differs per start (EV01-EV03 measured it) ->
                           the same document with its members sorted (json sort_keys) and /actuator/mappings' dispatcher rows sorted (their order
                           differs per start; every other list keeps its order); every name and value kept
  canon04.py prom FILE     /actuator/prometheus: the samples are per-start runtime values (uptime, memory, timers; the body's size moves
                           with them) -> the metric families only: '# TYPE <name> <type>' lines, sorted, one per line, the jvm_gc_* ones left out (they
                           appear when the collector runs a phase); any other family added or removed still changes the hash
  canon04.py selftest      the controls: each canonical form equal where only a per-start value moved, DIFFERENT where a real difference
                           was planted (a member's value, a family); the CSRF field mask keeps a field that is not _csrf"""
import json, re, sys

def _rows(d):
    # /actuator/mappings: the dispatcher servlets' rows come in an order that differs per start (EV04-FINISH measured it: the same 46
    # rows, order only) -> those rows sorted; every other list (servletFilters, servlets, ...) keeps its order
    for ctx in (d.get("contexts") or {}).values() if isinstance(d, dict) else ():
        ds = ((ctx or {}).get("mappings") or {}).get("dispatcherServlets") or {}
        for k, rows in ds.items():
            if isinstance(rows, list): ds[k] = sorted(rows, key=lambda r: json.dumps(r, sort_keys=True))
    return d
def cjson(t): return json.dumps(_rows(json.loads(t)), sort_keys=True, separators=(",", ":"))
def cprom(t):
    # the jvm_gc_* families appear only once the collector has run a given phase (EV04-FINISH measured jvm_gc_concurrent_phase_time_seconds
    # in one start and not the next: timing, not a request) -> left out and counted; every other family listed
    fam = sorted(set(l.strip() for l in t.splitlines() if l.startswith("# TYPE ")))
    keep = [f for f in fam if not f.startswith("# TYPE jvm_gc_")]
    return "prometheus families (jvm_gc_* left out: they follow the collector, not the requests) %d:\n%s\n" % (len(keep), "\n".join(keep))

FIELD = re.compile(r'((?:name="_csrf" type="hidden"|type="hidden" name="_csrf") value=")[^"]*')
def cfield(t): return FIELD.sub(r"\1<csrf>", t)

def selftest():
    ok = True
    def F(cond, fact):
        nonlocal ok; ok = ok and cond; print(f"  {'ok' if cond else 'FAILED'}: {fact}")
    a = '{"_links":{"self":{"href":"x"},"health":{"href":"y"}}}'; b = '{"_links":{"health":{"href":"y"},"self":{"href":"x"}}}'
    F(cjson(a) == cjson(b), "json: members reordered -> equal")
    F(cjson(a) != cjson(b.replace('"y"', '"z"')), "json: a member's value changed -> DIFFERENT (planted)")
    F(cjson(a) != cjson('{"_links":{"self":{"href":"x"}}}'), "json: a member removed -> DIFFERENT (planted)")
    m = lambda rows, filt: json.dumps({"contexts": {"application": {"mappings": {"dispatcherServlets": {"dispatcherServlet": rows}, "servletFilters": filt}}}})
    F(cjson(m([{"p": "/a"}, {"p": "/b"}], [1, 2])) == cjson(m([{"p": "/b"}, {"p": "/a"}], [1, 2])), "json: the dispatcher rows reordered -> equal")
    F(cjson(m([{"p": "/a"}, {"p": "/b"}], [1, 2])) != cjson(m([{"p": "/a"}, {"p": "/b"}], [2, 1])), "json: the servlet filters reordered -> DIFFERENT (planted)")
    F(cjson(m([{"p": "/a"}, {"p": "/b"}], [1, 2])) != cjson(m([{"p": "/a"}, {"p": "/c"}], [1, 2])), "json: a dispatcher row changed -> DIFFERENT (planted)")
    p1 = "# HELP up x\n# TYPE process_uptime_seconds gauge\nprocess_uptime_seconds 12.5\n# TYPE jvm_threads_live_threads gauge\njvm_threads_live_threads 31\n"
    p2 = "# HELP up x\n# TYPE jvm_threads_live_threads gauge\njvm_threads_live_threads 29\n# TYPE process_uptime_seconds gauge\nprocess_uptime_seconds 14.0\n"
    F(cprom(p1) == cprom(p2), "prom: samples moved, families the same -> equal")
    F(cprom(p1) != cprom(p2 + "# TYPE http_server_requests_seconds summary\n"), "prom: a family added -> DIFFERENT (planted)")
    F(cprom(p1) != cprom(p2.replace("gauge", "counter", 1)), "prom: a family's type changed -> DIFFERENT (planted)")
    F(cprom(p1) == cprom(p2 + "# TYPE jvm_gc_concurrent_phase_time_seconds summary\n"), "prom: a jvm_gc_* family appeared (the collector's timing) -> equal")
    v = "A" * 96
    F(cfield(f'<input type="hidden" name="_csrf" value="{v}"/>') == '<input type="hidden" name="_csrf" value="<csrf>"/>', "field: type, name, value order masked")
    F(cfield(f'<input name="_csrf" type="hidden" value="{v}"/>') == '<input name="_csrf" type="hidden" value="<csrf>"/>', "field: name, type, value order masked")
    F(v in cfield(f'<input type="hidden" name="customer" value="{v}"/>'), "field: another hidden field kept (planted)")
    return 0 if ok else 1

if __name__ == "__main__":
    a = sys.argv[1:]
    if a[0] == "selftest": sys.exit(selftest())
    t = open(a[1], encoding="utf-8", errors="replace").read()
    sys.stdout.write({"json": cjson, "prom": cprom, "field": cfield}[a[0]](t))
