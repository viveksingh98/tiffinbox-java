#!/usr/bin/env python3
"""readme07.py UNITDIR — writes UNITDIR/README.md from harness/README.tmpl: every {{name}} is a value read off a shipped capture (.r-*.out) by
the regexes below - never typed. A name whose regex finds nothing stops the generator (exit 1, README not written). The hook sentence is
written ONLY if T1's capture shows the second class refused on the first class's container's port (else the README says the hook is struck).
Prints the md5 it wrote."""
import hashlib, os, re, sys
u = sys.argv[1]
ks = [k for k in ("tree", "verify", "orders", "shapes", "exercise", "stale") if os.path.exists(f"{u}/.r-{k}.out")]
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in ks}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in ks}
V = {
 "tree": ("tree", r"HEAD:c11-unit04/after ([0-9a-f]{40})"),
 "files": ("tree", r"^  files: (\d+) · "), "plus": ("tree", r"added lines \(\^\+\[\^\+\]\): (\d+)"), "minus": ("tree", r"removed lines \(\^-\[\^-\]\): (\d+)"),
 "same": ("tree", r"the same bytes as harness/edit/u07-edit-set\.diff: (\w+)"), "main": ("tree", r"\(src/main or a pom\.xml\): (\d+)$"),
 "ann": ("tree", r"^  in after/: ([^\n]+)$"),
 "b1": ("tree", r"^B1 \(S11\.5's [^\n]*?: (B1 filed capture md5 [0-9a-f]{32} · runs \d+ · as expected \([^)]*\) \d+)"),
 "b1md5": ("tree", r"B1 filed capture md5 ([0-9a-f]{32})"), "b1k2": ("tree", r"kill events: 2 in (\d+) runs"), "b1k1": ("tree", r"1 in (\d+) runs$"),
 "b1n": ("tree", r"· runs (\d+) · as expected"),
 "s1b_pg": ("verify", r"^EVENTS verify-before: [^\n]*?(postgres containers \d+ create=\d+ start=\d+)"),
 "s1a_pg": ("verify", r"^EVENTS verify-after: [^\n]*?(postgres containers \d+ create=\d+ start=\d+)"),
 "s1b_ev": ("verify", r"^EVENTS verify-before: ((?!every|sessions)[^\n]+)$"), "s1a_ev": ("verify", r"^EVENTS verify-after: ((?!every|sessions)[^\n]+)$"),
 "s1a_dt": ("verify", r"^S1 after: (default-test: [^\n]+)$"), "s1a_ct": ("verify", r"^S1 after: (container-tests: \d+ classes[^\n]+)$"),
 "s1b_ct": ("verify", r"^S1 before: (container-tests: \d+ classes[^\n]+)$"),
 "s1a_w1": ("verify", r"^S1 after: witness, default-test's last: context cache: ([^\n]+)$"), "s1a_w2": ("verify", r"^S1 after: witness, container-tests' last: context cache: ([^\n]+)$"),
 "jar": ("verify", r"^J1 after: ([0-9a-f]{32}) "), "j1eq": ("verify", r"^J1 the six md5s equal: (\w+)$"),
 "oa": ("orders", r"^EVENTS orders-alphabetical: ((?!every|sessions)[^\n]+)$"), "or": ("orders", r"^EVENTS orders-reversealphabetical: ((?!every|sessions)[^\n]+)$"),
 "oa_t": ("orders", r"^S1b alphabetical: (container-tests: \d+ classes[^\n]+)$"), "or_t": ("orders", r"^S1b reversealphabetical: (container-tests: \d+ classes[^\n]+)$"),
 "o_w": ("orders", r"^S1b alphabetical: witness, the last: context cache: ([^\n]+)$"),
 "o_fp": ("orders", r"^S2 alphabetical: the two PostgreSQL ITs' SharedPostgres fingerprints [^\n]*?: (both 4 hex \w+ · equal \w+ · [^\n]+)$"),
 "o_fpr": ("orders", r"^S2 reversealphabetical: the two PostgreSQL ITs' SharedPostgres fingerprints [^\n]*?: (both 4 hex \w+ · equal \w+ · [^\n]+)$"),
 "o_db": ("orders", r"^S2 alphabetical: the database each answered: ([^\n]+)$"),
 "o_data": ("orders", r"^S2 alphabetical: data: ([^\n]+)$"), "o_datar": ("orders", r"^S2 reversealphabetical: data: ([^\n]+)$"),
 "beans_e": ("orders", r"^S2 alphabetical: CustomerEntityRepositoryIT · beans (\d+) "), "beans_a": ("orders", r"^S2 alphabetical: CustomerAggregatesIT · beans (\d+) "),
 "cdn": ("orders", r"^S2 alphabetical: CustomerAggregatesIT · beans \d+ · connectionDetails (\[[^\]]+\])"),
 "rev_first": ("orders", r"^S2 reversealphabetical: (\w+) · beans \d+ · [^\n]*started when the class ended: no$"),
 "s3": ("orders", r"^EVENTS orders-alphabetical: (every container's kills[^\n]+)$"),
 "t1_cls": ("shapes", r"^T1: [a-z-]* ?per class \(tests/failures/errors\): ([^\n]+)$"),
 "t1_ref": ("shapes", r"^T1: StaleBIT: (Caused by: [^\n]+)$"), "t1_port": ("shapes", r"^T1: the refused port = StaleAIT's container's mapped port \(compared before masking\): (\w+)"),
 "t1_ev": ("shapes", r"^EVENTS t1: ((?!every|sessions)[^\n]+)$"), "t1_w": ("shapes", r"^T1: witness, the last: context cache: ([^\n]+)$"),
 "sg": ("shapes", r"^SINGLE: the two classes' container [^\n]*?: (equal [^\n]+)$"), "sg_ev": ("shapes", r"^EVENTS single: ((?!every|sessions)[^\n]+)$"),
 "cf": ("shapes", r"^CFG: the two classes' containers [^\n]*?: (equal [^\n]+)$"), "cf_ev": ("shapes", r"^EVENTS cfg: ((?!every|sessions)[^\n]+)$"),
 "cf_w": ("shapes", r"^CFG: witness, the last: context cache: ([^\n]+)$"),
 "fi_rc": ("shapes", r"^FIRST: maven exit (\d+)$"), "fi_db": ("shapes", r"^FIRST: the database each test printed: ([^\n]+)$"),
 "fi_as": ("shapes", r"^FIRST: the assertion's failure lines \(expected: \"PostgreSQL\"\): (\d+) "), "fi_ev": ("shapes", r"^EVENTS first: ((?!every|sessions)[^\n]+)$"),
 "fi_rp": ("shapes", r"Spring's line 'Replacing 'dataSource' DataSource bean with embedded version': (\d+)$"),
 "f1": ("shapes", r"^F1 wrongWait: (org\.testcontainers\.containers\.ContainerLaunchException)"), "f2": ("shapes", r"^F2 imageAbsent: (com\.github\.dockerjava\.api\.exception\.NotFoundException: Status 404)"),
 "f3": ("shapes", r"^F3: [^\n]*the line '(Could not find a valid Docker environment\. Please check configuration\.)': yes$"),
 "ex_q": ("exercise", r"^EXERCISE — exercise/check\.sh: \"([^\"]+)\""), "ex_s": ("exercise", r"^the solution, in one sentence: \"([^\"]+)\""),
 "ex_b": ("exercise", r"^broken: [^\n]*?· (classes [^\n]+)$"), "ex_sol": ("exercise", r"^solution: [^\n]*?· (classes [^\n]+)$"),
 "ex_nm1": ("exercise", r"^near-miss-own: [^\n]*?· (classes [^\n]+)$"), "ex_nm2": ("exercise", r"^near-miss-delete: [^\n]*?· (classes [^\n]+)$"),
 "builders": ("stale", r"^-- 3\. [^\n]*\n((?:   _builders/[^\n]+\n)+)"),
 "rereads": ("stale", r"^-- 2\. [^\n]*\n((?:   c11-unit0[^\n]+\n)+)"),
 "titles": ("stale", r"^-- 5\. [^\n]*\n((?:   Course [^\n]+\n)+)"),
}
vals = {}
for k, (c, rx) in V.items():
    m = re.search(rx, cap.get(c, ""), re.M)
    if not m:
        print(f"readme07: {k}: not found in .r-{c}.out"); sys.exit(1)
    vals[k] = m.group(1).strip()
for k in ("builders", "rereads"): vals[k] = ", ".join(f"`{x.strip()}`" for x in vals[k].splitlines())
vals["titles"] = "; ".join(x.strip() for x in vals["titles"].splitlines())
vals["rev_no"] = str(len(re.findall(r"^S2 reversealphabetical: \w+ · beans \d+ · [^\n]*started when the class ended: no$", cap["orders"], re.M)))
vals["ex_qn"] = str(len(vals["ex_q"].split())); vals["ex_sn"] = str(len(vals["ex_s"].split()))
vals["hook"] = ('**Allowed, as captured:** "Two test classes, one cached context, and the second one cannot reach its database." — T1 above: '
                'the second class refused on the first class\'s container\'s port, two containers by the events.') if vals["t1_port"] == "yes" else \
               '**STRUCK:** T1 did not show the second class refused on the first class\'s port.'
for k, v in md5.items(): vals["md5_" + k] = v
vals["md5s"] = " · ".join(f"{k} `{v}`" for k, v in md5.items())
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
miss = sorted(set(re.findall(r"\{\{(\w+)\}\}", t)) - set(vals))
if miss: print("readme07: template names with no value:", miss); sys.exit(1)
out = re.sub(r"\{\{(\w+)\}\}", lambda m: vals[m.group(1)], t)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("README.md written:", hashlib.md5(out.encode()).hexdigest(), "·", len(out.splitlines()), "lines")
