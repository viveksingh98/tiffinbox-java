#!/usr/bin/env python3
"""readme05.py UNITDIR — writes UNITDIR/README.md from harness/README.tmpl: every {{name}} is a value read off a shipped capture (.r-*.out) by
the regexes below - never typed. A name whose regex finds nothing stops the generator (exit 1, README not written). VERIFY=0 (or no
.r-verify.out) writes the L2 section as NOT MEASURED on this tree. Prints the md5 it wrote."""
import hashlib, os, re, sys
u = sys.argv[1]
ver = os.environ.get("VERIFY", "1") == "1" and os.path.exists(f"{u}/.r-verify.out")
ks = [k for k in ("tree", "core", "verify", "exercise", "stale") if os.path.exists(f"{u}/.r-{k}.out") and (k != "verify" or ver)]
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in ks}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in ks}
L1 = r"^  +LAYER "
V = {
 "tree": ("tree", r"HEAD:c11-unit04/after ([0-9a-f]{40})"),
 "classes": ("core", r"^  +the reports: (\d+) classes · \d+ tests"), "tests": ("core", r"^  +the reports: \d+ classes · (\d+) tests"),
 "l_none": ("core", L1 + r"no context: (\d+ / \d+) "), "l_min": ("core", L1 + r"minimal context: (\d+ / \d+) "),
 "l_slice": ("core", L1 + r"slice: (\d+ / \d+) "), "l_mock": ("core", L1 + r"full MOCK: (\d+ / \d+) "), "l_rp": ("core", L1 + r"full RANDOM_PORT: (\d+ / \d+) "),
 "s_min": ("core", L1 + r"minimal context: \d+ / \d+ · (contexts \d+ · beans [^·]+· TiffinBox's [^·]+· web server \S+)"),
 "s_slice": ("core", L1 + r"slice: \d+ / \d+ · (contexts \d+ · beans [^·]+· TiffinBox's [^·]+· web server \S+)"),
 "s_mock": ("core", L1 + r"full MOCK: \d+ / \d+ · (contexts \d+ · beans [^·]+· TiffinBox's [^·]+· web server \S+)"),
 "s_rp": ("core", L1 + r"full RANDOM_PORT: \d+ / \d+ · (contexts \d+ · beans [^·]+· TiffinBox's [^·]+· web server \S+)"),
 "sum": ("core", r"^  +SUM of the layers: (\d+ classes / \d+ tests · the reports' totals \d+ / \d+ · EQUAL)$"),
 "full": ("core", r"^  +DERIVED tests that start the whole application \(full MOCK \+ full RANDOM_PORT\): (\d+) of \d+$"),
 "none": ("core", r"^  +DERIVED tests that start no context: (\d+) of \d+$"),
 "ctxs": ("core", r"^  +DERIVED contexts the census numbered in this run: (\d+)$"),
 "witness": ("core", r"^  -- the witness's lines \(ContextCacheReport, the tree's own\): \d+ · last: (context cache: [^\n]+)$"),
 "byname": ("core", r"^  BY NAME: (\d+ classes / \d+ tests)"), "byname_spread": ("core", r"^  BY NAME, spread over the census layers: ([^\n]+)$"),
 "words": ("core", r"^  the NAME rule \(a name rule, not a layer\): a class counts when its simple name contains one of these \d+ words: ([^\n]+)$"),
 "core_sf": ("core", r"^  tiffinbox-core's Surefire in this run: ([^\n]*?) · reports: \d+$"),
 "core_files": ("core", r"^  files under tiffinbox-core/src/test in after/: (\d+)"),
 "arglines": ("core", r"^  every pom\.xml line that sets the locale argLine[^\n]*\n((?:    [^\n]+\n)+)"),
 "ex_q": ("exercise", r"^EXERCISE — exercise/check\.sh: \"([^\"]+)\""),
 "ex_s": ("exercise", r"^the solution, in one sentence: \"([^\"]+)\""),
 "ex_broken": ("exercise", r"^broken: rc \d+ · .*census row: ([^\n]+?) · layer counts"), "ex_broken_v": ("exercise", r"^broken: rc \d+ · .* · ((?:NOT SOLVED|SOLVED|REFUSED)[^\n]*)$"),
 "ex_sol": ("exercise", r"^solution: rc \d+ · .*census row: ([^\n]+?) · layer counts"), "ex_sol_v": ("exercise", r"^solution: rc \d+ · .* · ((?:NOT SOLVED|SOLVED|REFUSED)[^\n]*)$"),
 "ex_nm1": ("exercise", r"^near-miss-no-assertion: rc \d+ · .* · ((?:NOT SOLVED|SOLVED|REFUSED)[^\n]*)$"),
 "ex_nm2": ("exercise", r"^near-miss-deleted: rc \d+ · .* · ((?:NOT SOLVED|SOLVED|REFUSED)[^\n]*)$"),
 "u22_53": ("stale", r"^    U22 :53 byte-exact: ([^\n]+)$"), "u22_66": ("stale", r"^    U22 :66 byte-exact: ([^\n]+)$"),
 "u22_live": ("stale", r"^    U22: [^\n]* · LIVE (\w+) · "),
 "pyramid": ("stale", r"^    files read: \d+ · hits: (\d+)$"),
 "failsafe": ("stale", r"maven-failsafe-plugin lines in \.\./c11-unit04/after/tiffinbox-web/pom\.xml: (\d+)"),
}
if ver:
    V.update({
     "v_slice": ("verify", r"^verify:   +LAYER slice: (\d+ / \d+) "), "v_rp": ("verify", r"^verify:   +LAYER full RANDOM_PORT: (\d+ / \d+) "),
     "v_sum": ("verify", r"^verify:   +SUM of the layers: (\d+ classes / \d+ tests · the reports' totals \d+ / \d+ · EQUAL)$"),
     "v_207": ("verify", r"^verify: DERIVED \(both executions[^)]*\): tests that start the whole application (\d+ of \d+)"),
     "v_fullit": ("verify", r"^verify: container-tests classes on a full context: \d+ · ([^\n]+)$"),
     "v_loop": ("verify", r"^verify: containers with Ports \d+ · one published port each, on loopback only: (\d+) · other: 0$"),
    })
vals = {}
for k, (c, rx) in V.items():
    m = re.search(rx, cap.get(c, ""), re.M)
    if not m:
        print(f"readme05: {k}: not found in .r-{c}.out"); sys.exit(1)
    vals[k] = m.group(1).strip()
vals["arglines"] = " · ".join(f"`{x.strip()}`" for x in vals["arglines"].splitlines())
if ver:
    vals["l2"] = (f"**MEASURED (containers on, loopback: {vals['v_loop']} containers, one published port each).** The container-tests execution "
                  f"(a second Surefire execution of the web POM, report folder `surefire-reports-it` — not Failsafe; Failsafe is C11-7, named forward to U24): "
                  f"slice {vals['v_slice']} · full RANDOM_PORT {vals['v_rp']} · sum {vals['v_sum']}. The full one: {vals['v_fullit']}. "
                  f"Over both executions of that one `verify` run, the tests that start the whole application: **{vals['v_207']}** (said only with that scope).")
else:
    vals["l2"] = ("**NOT MEASURED on this tree** (this receipt ran with VERIFY=0): no slide and no spoken word carries 6 / 15, \"5 slices + 1 full\" "
                  "or 172 of 207.")
for k, v in md5.items(): vals["md5_" + k] = v
vals["md5s"] = " · ".join(f"{k} `{v}`" for k, v in md5.items())
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
miss = sorted(set(re.findall(r"\{\{(\w+)\}\}", t)) - set(vals))
if miss: print("readme05: template names with no value:", miss); sys.exit(1)
out = re.sub(r"\{\{(\w+)\}\}", lambda m: vals[m.group(1)], t)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("README.md written:", hashlib.md5(out.encode()).hexdigest(), "·", len(out.splitlines()), "lines")
