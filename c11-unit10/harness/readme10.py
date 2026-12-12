#!/usr/bin/env python3
"""readme10.py UNITDIR — writes UNITDIR/README.md from harness/README.tmpl (readme08's form): every {{name}} is a value read off a shipped
capture (.r-*.out) by the regexes below - never typed. A name whose regex finds nothing stops the generator (exit 1, README not written). The
hook sentence is written ONLY if R2's lines show create 0 / start 0 by Docker's events AND the same container AND R1's row read (else the
README says the hook is STRUCK). Prints the md5 it wrote."""
import hashlib, os, re, sys
u = sys.argv[1]
ks = [k for k in ("tree", "reuse", "s1", "par", "exercise", "stale") if os.path.exists(f"{u}/.r-{k}.out")]
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in ks}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in ks}
EVL = r": (create=\d+ start=\d+ stop=\d+ kill=\d+ die=\d+ destroy=\d+) · present by the label after the run: \d+$"
V = {
 "tree": ("tree", r"HEAD:c11-unit08/after ([0-9a-f]{40})"), "same": ("tree", r"byte for byte \(target/ excluded\): (\w+)$"),
 "r1_ev": ("reuse", r"^R1 EVENTS label=c11\.reuse=<rid>-A" + EVL), "r2_ev": ("reuse", r"^R2 EVENTS label=c11\.reuse=<rid>-A" + EVL),
 "r3_ev": ("reuse", r"^R3 EVENTS label=c11\.reuse=<rid>-B" + EVL), "r4_ev": ("reuse", r"^R4 EVENTS label=c11\.reuse=<rid>-C" + EVL),
 "r1_rows": ("reuse", r"^R1 [^\n]*rows found before the run (\[[^]]*\])"), "r2_rows": ("reuse", r"^R2 [^\n]*rows found before the run (\[[^]]*\])"),
 "r3_rows": ("reuse", r"^R3 [^\n]*rows found before the run (\[[^]]*\])"), "r4_rows": ("reuse", r"^R4 [^\n]*rows found before the run (\[[^]]*\])"),
 "r2_cmp": ("reuse", r"^R2 compared with R1: ([^\n]+)$"), "r2_tc": ("reuse", r"^R2 [^\n]*TC lines: ([^\n]+)$"),
 "r4_warn": ("reuse", r"^R4 the warning as THIS tree prints it \(after the logger's ' -- '\): ([^\n]+?) · its level: WARN$"),
 "r4_stop": ("reuse", r"^R4 the test's own stop line \([^\n]*\): (\d+) · "),
 "l1_n": ("reuse", r"^L1 labels \([^\n]*\): (\d+)$"), "l1_keys": ("reuse", r"^L1 labels [^\n]*\n((?:   [^\n]+\n)+)"),
 "l1_sess": ("reuse", r"^L1 the session label [^\n]*: (\d+)$"),
 "c1_sess": ("reuse", r"^C1 R1's session id [^\n]*sessionId=<session>: (\d+) · "), "c1_lab": ("reuse", r"^C1 R1's session id [^\n]* · by label=c11\.reuse=<rid>-A: (\d+)$"),
 "c1_rm": ("reuse", r"^C1 (removed in all [^\n]+)$"),
 "s1_ev": ("s1", r"^S1 EVENTS session <session>: ([^\n]+)$"), "s1_d": ("s1", r"^S1 summary 1: ([^·\n]+?) · "), "s1_dw": ("s1", r"^S1 summary 1: [^\n]*the witness before it: ([^\n]+)$"),
 "s1_c": ("s1", r"^S1 summary 2: ([^·\n]+?) · "), "s1_cw": ("s1", r"^S1 summary 2: [^\n]*the witness before it: ([^\n]+)$"),
 "s1_sess": ("s1", r"^S1 sessions that created a container in the window: (\d+) "), "s1_fork": ("s1", r"^S1 one fork [^\n]*?: (forkCount [^\n]+)$"),
 "p1_s": ("par", r"^P1 sequential containers created before the first start: ([^\n]+)$"), "p1_sp": ("par", r"^P1 sequential the create/start pattern: ([^\n]+)$"),
 "p1_p": ("par", r"^P1 parallel containers created before the first start: ([^\n]+)$"),
 "p2_s": ("par", r"^P2 sessions per run: ([^\n]+)$"), "p2_x": ("par", r"^P2 starts per fork \(sorted, largest first\): ([^\n]+)$"),
 "p2_t": ("par", r"^P2 (maven-exit/summary/classes/Downloading/pulls: [^\n]+)$"),
 "p3_t": ("par", r"^P3 tests run/Downloading: ([^\n]+)$"), "p3_r": ("par", r"^P3 each run red \(failures \+ errors > 0\): ([^\n]+)$"),
 "p3_seq": ("par", r"^P3 the same execution run sequentially on the same tree \(S1's default-test summary, \.r-s1\.out, this receipt\): ([^\n]+)$"),
 "p4_f": ("par", r"^P4 fixed (builds that started their container: [^\n]+)$"), "p4_l": ("par", r"^P4 fixed the loser: ([^\n]+)$"),
 "p4_txt": ("par", r"^P4 fixed Docker's text, the part after 'Bind for': ([^\n]+)$"), "p4_x": ("par", r"^P4 fixed the loser's exception chain \(EV10P4 lines\): ([^\n]+)$"),
 "p4_p": ("par", r"^P4 picked (builds that started their container: [^\n]+)$"),
 "ex_q": ("exercise", r"^EXERCISE — exercise/check\.sh: \"([^\"]+)\""), "ex_qn": ("exercise", r"^EXERCISE — [^\n]*\" \((\d+) words by wc -w"),
 "ex_s": ("exercise", r"^the solution, in one sentence: \"([^\"]+)\""), "ex_sn": ("exercise", r"^the solution, in one sentence: \"[^\"]+\" \((\d+) words\)"),
 "stale": ("stale", r"^(-- 1\. [\s\S]+)\Z"),
}
vals = {}
for k, (c, rx) in V.items():
    m = re.search(rx, cap.get(c, ""), re.M)
    if not m:
        print(f"readme10: {k}: not found in .r-{c}.out"); sys.exit(1)
    vals[k] = m.group(1).strip()
vals["l1_keys"] = ", ".join("`" + x.strip() + "`" for x in vals["l1_keys"].splitlines())
vals["stale"] = "\n".join("    " + x for x in vals["stale"].splitlines())
rows = re.findall(r"^([a-z-]+): run 2 create (\d+) · id = run 1's: (yes|no) · run 1's row read: (yes|no) -> ([^\n]+)$", cap["exercise"], re.M)
vals["ex_rows"] = "| answer | run 2 create (Docker) | id = run 1's | run 1's row read | verdict |\n|---|---|---|---|---|\n" + "\n".join(f"| `{a}` | {c} | {e} | {r} | {v} |" for a, c, e, r, v in rows)
hook = (vals["r2_ev"].startswith("create=0 start=0") and vals["r2_rows"] == "[r1]"
        and "the run's own id = R1's: yes" in vals["r2_cmp"] and "R1's row read: yes" in vals["r2_cmp"])
vals["hook"] = ('**Allowed, as captured, on R2\'s lines:** "The second run created no container, and found the first run\'s data inside it." — '
                f'`R2 EVENTS … {vals["r2_ev"]}` and `rows found before the run {vals["r2_rows"]}`.') if hook else '**STRUCK:** R2 did not show create 0 with the same container and R1\'s row.'
vals["md5s"] = " · ".join(f"{k} `{v}`" for k, v in md5.items())
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
miss = sorted(set(re.findall(r"\{\{(\w+)\}\}", t)) - set(vals))
if miss: print("readme10: template names with no value:", miss); sys.exit(1)
out = re.sub(r"\{\{(\w+)\}\}", lambda m: vals[m.group(1)], t)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("readme10: wrote README.md", hashlib.md5(out.encode()).hexdigest())
