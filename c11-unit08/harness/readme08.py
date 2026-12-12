#!/usr/bin/env python3
"""readme08.py UNITDIR — writes UNITDIR/README.md from harness/README.tmpl: every {{name}} is a value read off a shipped capture (.r-*.out) by
the regexes below - never typed. A name whose regex finds nothing stops the generator (exit 1, README not written). The hook sentence is
written ONLY if W1's capture shows the property on H2's URL AND PostgreSQL answering (else the README says the hook is struck). Prints the md5
it wrote."""
import hashlib, os, re, sys
u = sys.argv[1]
ks = [k for k in ("tree", "p0", "wirings", "d1", "exercise", "stale") if os.path.exists(f"{u}/.r-{k}.out")]
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in ks}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in ks}
V = {
 "tree": ("tree", r"HEAD:c11-unit07/after ([0-9a-f]{40})"),
 "plus": ("tree", r"added lines \(\^\+\[\^\+\]\): (\d+)"), "same": ("tree", r"the same bytes as harness/edit/u08-edit-set\.diff: (\w+)"),
 "main": ("tree", r"\(src/main or a pom\.xml\): (\d+)$"), "ann": ("tree", r"^  in after/: ([^\n]+)$"), "mig": ("tree", r"^  Flyway migrations in after/ \([^)]*\): (\d+)$"),
 "p0_rc": ("p0", r"^p0: clean package -pl tiffinbox-web -am · maven exit (\d+)$"), "p0_t": ("p0", r"^p0: (default-test: [^\n]+)$"),
 "p0_ev": ("p0", r"^EVENTS p0 window \(label org\.testcontainers=true\): ([^\n]+)$"), "p0_c": ("p0", r"^p0: census bean counts \(count: classes\): ([^\n]+)$"),
 "ref_t": ("p0", r"^p0-ref: (default-test: [^\n]+)$"),
 "ref_c": ("p0", r"^p0-ref: census bean counts \(count: classes\): ([^\n]+)$"), "ref_ev": ("p0", r"^EVENTS p0-ref window \(label org\.testcontainers=true\): ([^\n]+)$"),
 "pl_rc": ("p0", r"^p0-plant: clean package -pl tiffinbox-web -am · maven exit (\d+)$"), "pl_t": ("p0", r"^p0-plant: (default-test: [^\n]+)$"),
 "pl_ev": ("p0", r"^EVENTS p0-plant window \(label org\.testcontainers=true\): ([^\n]+)$"), "pl_c": ("p0", r"^p0-plant: census bean counts \(count: classes\): ([^\n]+)$"),
 "pl_jar": ("p0", r"^p0-plant: the jar after this run: ([^\n]+)$"),
 "jar": ("p0", r"^J1 after: ([0-9a-f]{32}) "), "j1eq": ("p0", r"^J1 the six md5s equal: (\w+)"), "j1lib": ("p0", r"^J1 BOOT-INF/lib: ([^\n]+)$"),
 "b1": ("p0", r"^B1 [^\n]*?: (EMPTY[^\n]+)$"),
 "w1_db": ("wirings", r"^w1: [^\n]*?the database: ([^\n]+)$"), "w1_p": ("wirings", r"^w1: [^\n]*?(spring\.datasource\.url=[^\n]+)$"),
 "w1_cd": ("wirings", r"^w1: [^\n]*?JdbcConnectionDetails beans (\d+ \w+)="), "w1_c": ("wirings", r"^w1: EV08C W1ServiceConnectionIT connectionDetails (\d+) "),
 "w1_ev": ("wirings", r"^EVENTS w1: ((?!every|sessions)[^\n]+)$"),
 "w2_db": ("wirings", r"^w2: [^\n]*?the database: ([^\n]+)$"), "w2_p": ("wirings", r"^w2: [^\n]*?(spring\.datasource\.url=[^\n]+)$"),
 "w2_cd": ("wirings", r"^w2: [^\n]*?JdbcConnectionDetails beans (\d+ \w+=\S+)"), "w2_ev": ("wirings", r"^EVENTS w2: ((?!every|sessions)[^\n]+)$"),
 "w3_db": ("wirings", r"^w3: [^\n]*?(\(container running: \w+\) the database: [^\n]+)$"), "w3_t": ("wirings", r"^w3: (container-tests: [^\n]+)$"),
 "w3c_t": ("wirings", r"^w3c: (container-tests: [^\n]+)$"), "w3c_l": ("wirings", r"^w3c: the check's lines: ([^\n]+)$"),
 "w3_ev": ("wirings", r"^EVENTS w3: ((?!every|sessions)[^\n]+)$"),
 "c1_t": ("wirings", r"^c1: (container-tests: [^\n]+)$"), "c1_ev": ("wirings", r"^EVENTS c1: ((?!every|sessions)[^\n]+)$"),
 "d1_ni": ("d1", r"^d1: the Javadoc's command, no install first: ([^\n]+)$"), "d1_ls": ("d1", r"^d1: listeners 22170-22179 \(lsof\): ([^\n]+?) ?$"),
 "d1_sk": ("d1", r"^d1: the app JVM's listening sockets: ([^\n]+?) ?$"), "d1_h": ("d1", r"^d1: GET /actuator/health -> ([^\n]+)$"),
 "d1_mv": ("d1", r"^d1: maven \(spring-boot:test-run\) (exit [^\n]+)$"), "d1_fw": ("d1", r"^d1: Flyway's count read off its line: (\d+)$"),
 "d1_ev": ("d1", r"^EVENTS d1 \(session of the bean container, the whole window\): ([^\n]+)$"), "d1_af": ("d1", r"^d1: after: ([^\n]+)$"),
 "d1_pw": ("d1", r"^d1: (Boot's generated security password lines: [^\n]+)$"), "d1_ct": ("d1", r"^d1: the container: ([^\n]+)$"),
 "ex_q": ("exercise", r"^EXERCISE — exercise/check\.sh: \"([^\"]+)\""), "ex_s": ("exercise", r"^the solution, in one sentence: \"([^\"]+)\""),
 "ex_b": ("exercise", r"^broken: ([^\n]+)$"), "ex_1": ("exercise", r"^step1: ([^\n]+)$"), "ex_sol": ("exercise", r"^solution: ([^\n]+)$"),
 "ex_alt": ("exercise", r"^alt-dynamic: ([^\n]+)$"), "ex_nd": ("exercise", r"^near-miss-delete: ([^\n]+)$"), "ex_nm": ("exercise", r"^near-miss-mode: ([^\n]+)$"),
 "titles": ("stale", r"^-- 5\. [^\n]*\n((?:   Course \d U\d+: [^\n]+\n)+)"),
}
vals = {}
for k, (c, rx) in V.items():
    m = re.search(rx, cap.get(c, ""), re.M)
    if not m:
        print(f"readme08: {k}: not found in .r-{c}.out"); sys.exit(1)
    vals[k] = m.group(1).strip()
vals["titles"] = "; ".join(x.strip() for x in vals["titles"].splitlines())
vals["ex_qn"] = str(len(vals["ex_q"].split())); vals["ex_sn"] = str(len(vals["ex_s"].split()))
c1 = re.findall(r"^c1: EV08C (\w+) connectionDetails (\d+) \{([^\n]*)\}$", cap["wirings"], re.M)
vals["c1_rows"] = "\n".join(f"| {c} | {n} | {', '.join('`' + x.split('=')[0].strip() + '`' for x in b.split(', '))} |" for c, n, b in c1)
hook = vals["w1_p"].startswith("spring.datasource.url=jdbc:h2:") and vals["w1_db"].endswith("· PostgreSQL")
vals["hook"] = ('**Allowed, as captured, on these two W1 lines side by side:** "The property still says H2. The test talks to PostgreSQL." — '
                f'`{vals["w1_p"]}` and `the database: {vals["w1_db"]}`.') if hook else '**STRUCK:** W1 did not show the property on H2 while PostgreSQL answered.'
vals["md5s"] = " · ".join(f"{k} `{v}`" for k, v in md5.items())
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
miss = sorted(set(re.findall(r"\{\{(\w+)\}\}", t)) - set(vals))
if miss: print("readme08: template names with no value:", miss); sys.exit(1)
out = re.sub(r"\{\{(\w+)\}\}", lambda m: vals[m.group(1)], t)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("README.md written:", hashlib.md5(out.encode()).hexdigest(), "·", len(out.splitlines()), "lines")
