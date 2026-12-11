#!/usr/bin/env python3
"""readme06.py UNITDIR — writes UNITDIR/README.md from harness/README.tmpl: every {{name}} is a value read off a shipped capture (.r-*.out) by
the regexes below - never typed. A name whose regex finds nothing stops the generator (exit 1, README not written). The hook sentence is
written ONLY if K1's capture shows the same container up after the kill (else the README says the hook is struck). Prints the md5 it wrote."""
import hashlib, os, re, sys
u = sys.argv[1]
ks = [k for k in ("tree", "life", "exercise", "stale") if os.path.exists(f"{u}/.r-{k}.out")]
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in ks}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in ks}
V = {
 "tree": ("tree", r"HEAD:c11-unit04/after ([0-9a-f]{40})"),
 "c1": ("life", r"^C1 \$ (docker ps [^\n]+)$"), "c1row": ("life", r"^   (rows 1 · <id12>\|[^\n]+)$"),
 "nlab": ("life", r"^   labels: (\d+) · "), "labels": ("life", r"^   labels: \d+ · \{\{json \.Config\.Labels\}\} = (\{[^\n]+\})$"),
 "cimg": ("life", r"^   Config\.Image = (\S+) · "), "mounts": ("life", r"^   (Mounts: \d+ · [^\n]+)$"),
 "pb": ("life", r"^   HostConfig\.PortBindings = (\S+) · "), "envs": ("life", r"^   Config\.Env, the POSTGRES_ names: ([A-Z_ ]+)· "),
 "ready": ("life", r"^   lines 'database system is ready to accept connections': (\d+ · the last: [^\n]+)$"),
 "k1rc": ("life", r"^K1 kill -9 .*· Maven exit (\d+)$"),
 "k1a": ("life", r"^K1 Surefire: (The forked VM terminated without properly saying goodbye\. VM crash or System\.exit called\?) \("),
 "k1b": ("life", r"^K1 Surefire: (Process Exit Code: 137) \("),
 "k1row": ("life", r"^   (rows \d+ · <id12> \(the same container as C1\)[^\n]*|rows 0 · the container is GONE)$"),
 "k1ev": ("life", r"^K1 EVENTS session <session> [^\n]*: (create=[^\n]+)$"),
 "k1vol": ("life", r"^K1 volumes: ([^\n]+)$"),
 "c4ev": ("life", r"^C4 EVENTS session <session>, [^\n]*: (create=[^\n]+)$"),
 "c4left": ("life", r"^C4 (left by the session label: [^\n]+)$"), "c4vol": ("life", r"^C4 volumes \(docker volume ls -q \| wc -l\): ([^\n]+)$"),
 "l1": ("life", r"^L1 (Maven exit [^\n]+)$"), "l1rows": ("life", r"^L1 \$ docker ps [^\n]*: (rows \d+)$"),
 "l1ev": ("life", r"^L1 EVENTS session <session>, [^\n]*: (create=[^\n]+)$"), "l1d": ("life", r"^L1 (the destroy event before Maven returned: [^\n]+)$"),
 "l1stop": ("life", r"^L1 stop\(\) calls in the leak method's source: (\d+)$"), "hookjar": ("life", r"^L1 READ [^\n]*: (\d+)$"),
 "r1": ("life", r"^R1 Testcontainers' line, as this run prints it: (Ryuk has been disabled\.[^(]+) \("),
 "r1where": ("life", r"^R1 where Ryuk is switched off: ([^\n]+)$"), "ryukimg": ("life", r"^R1 Ryuk ON: NOT MEASURED - images named testcontainers/ryuk on this machine: (\d+)"),
 "pulls": ("life", r"image pull events since this part began: (\d+)"),
 "ex_q": ("exercise", r"^EXERCISE — exercise/check\.sh: \"([^\"]+)\""), "ex_s": ("exercise", r"^the solution, in one sentence: \"([^\"]+)\""),
 "ex_b": ("exercise", r"^broken \(for solution\): [^\n]*?· (left by the run's session [^\n]+)$"),
 "ex_sol": ("exercise", r"^solution: exercise/solution\.sh printed [^\n]*?· (left by [^\n]+)$"),
 "ex_nm": ("exercise", r"^near-miss-rm-f: exercise/near-miss-rm-f\.sh printed [^\n]*?· (left by [^\n]+)$"),
 "dl": ("exercise", r"lines 'Downloading from' in them: (\d+)$"),
 "u39": ("stale", r":161 carries, byte-exact: ([^\n]+)$"),
 "c5_16": ("stale", r"^    U16: [^\n]*title line: # Unit 16 — ([^·]+) · LIVE (\w+)"), "c5_17": ("stale", r"^    U17: [^\n]*title line: # Unit 17 — ([^·]+) · LIVE (\w+)"),
 "c8": ("stale", r"^\(c\) [^\n]*\n((?:    U\d\d: [^\n]+\n)+)"),
 "readme_kill": ("stale", r"'a test JVM killed by force leaves its container' at: (\S+)"),
}
vals = {}
for k, (c, rx) in V.items():
    m = re.search(rx, cap.get(c, ""), re.M)
    if not m:
        print(f"readme06: {k}: not found in .r-{c}.out"); sys.exit(1)
    vals[k] = m.group(1).strip() if k not in ("c5_16", "c5_17") else f"*{m.group(1).strip()}* (LIVE {m.group(2)})"
vals["c8"] = "; ".join(re.sub(r"^U(\d\d): # Unit \d+ — (.*?) · LIVE (\w+) · .*$", r"U\1 *\2* (LIVE \3)", x.strip()) for x in vals["c8"].splitlines())
for k in ("c1", "c1row"): vals[k] = vals[k].replace("|", "\\|")
vals["ex_qn"] = str(len(vals["ex_q"].split())); vals["ex_sn"] = str(len(vals["ex_s"].split()))
up = vals["k1row"].startswith("rows 1 ")
vals["hook"] = ('**Allowed, as captured:** "Kill the test JVM and the database it started keeps running." — K1 above, in that order: Surefire\'s two '
                'lines, the same container `Up <age>` by its session label, its EVENTS with no `kill` / `die` / `destroy`.') if up else \
               ('**STRUCK:** K1 shows the container gone after the kill; the lesson\'s turn is the JVM hook (L1).')
for k, v in md5.items(): vals["md5_" + k] = v
vals["md5s"] = " · ".join(f"{k} `{v}`" for k, v in md5.items())
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
miss = sorted(set(re.findall(r"\{\{(\w+)\}\}", t)) - set(vals))
if miss: print("readme06: template names with no value:", miss); sys.exit(1)
out = re.sub(r"\{\{(\w+)\}\}", lambda m: vals[m.group(1)], t)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("README.md written:", hashlib.md5(out.encode()).hexdigest(), "·", len(out.splitlines()), "lines")
