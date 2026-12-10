#!/usr/bin/env python3
"""readme02.py UNITDIR — writes UNITDIR/README.md from harness/README.tmpl: every {{name}} is a value read off a shipped capture (.r-*.out) by
the regex below - never typed. A name whose regex finds nothing stops the generator (exit 1, README not written). Prints the md5 it wrote."""
import hashlib, re, sys
u = sys.argv[1]
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in ("build", "core", "verify", "seven", "stale", "exercise")}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in ("build", "core", "verify", "seven", "stale", "exercise")}
V = {
 "files": ("build", r"^  files: (\d+) · "), "added": ("build", r"added lines \(\^\+\[\^\+\]\): (\d+)"), "removed": ("build", r"removed lines \(\^-\[\^-\]\): (\d+)"),
 "main": ("build", r"main code files in the diff \(src/main or a pom\.xml\): (\d+)"),
 "binds_before": ("build", r"^  before/ src/test: bindIpAndPort (\d+)"), "binds_after": ("build", r"^  after/ src/test: bindIpAndPort (\d+)"),
 "hash_before": ("build", r"before/ ([0-9a-f]{32}) ·"), "hash_c10": ("build", r"\.\./c10-unit43/after ([0-9a-f]{32})"), "hash_after": ("build", r"after/ ([0-9a-f]{32})$"),
 "jar": ("core", r"^  after: maven exit 0 · jar md5 ([0-9a-f]{32})"), "libs": ("core", r"^  after: maven exit 0 · jar md5 [0-9a-f]{32} · BOOT-INF/lib jars (\d+)"),
 "classes": ("core", r"^  after: (\d+) classes · \d+ tests"), "tests": ("core", r"^  after: \d+ classes · (\d+) tests"),
 "w_after": ("core", r"-- the witness's lines, after: (\d+)"), "w_bw": ("core", r"-- the witness's lines, bw: (\d+)"),
 "w_last": ("core", r"-- the witness's lines, after: \d+\n(?:    .*\n)*?    (context cache: \d+ contexts loaded in this test JVM, \d+ held, last by \w+)\n  -- the witness's lines, bw"),
 "census_new": ("core", r"Spring test classes seen, (\d+) contexts NEW"), "census_classes": ("core", r"census: (\d+) Spring test classes seen"),
 "ctr_tests": ("verify", r"^after:   container-tests: (\d+ classes · \d+ tests) · 0 failures"), "loopback": ("verify", r"^after: containers with Ports (\d+) · (?:one published port each, on loopback only|loopback-only, one port each): \d+"),
 "fork_end": ("core", r"^  at the last context's reading \(ctx#\d+\): (\d+ listening sockets · \d+ matched to a 'Tomcat started on port' line · \d+ UNMATCHED[^\n]*)"),
 "ldap": ("core", r"^  (ctx#\d+ \(DirectoryLoginTest\): listeners \d+, new \d+: [^\n]*)"),
 "seven_anon": ("seven", r"^  anon: [^:]*: (EQUAL|DIFFER)"), "seven_signed": ("seven", r"^  signed: [^:]*: (EQUAL|DIFFER)"),
 "seven_statuses_anon": ("seven", r"^  anon: .*statuses: ([0-9 ]+)\)"), "seven_statuses_signed": ("seven", r"^  signed: .*statuses: ([0-9 ]+)\)"),
 "natural_line": ("core", r"aListenerHearsANewCustomer: (java\.util\.concurrent\.TimeoutException \(FeedTest\.java:\d+\))"),
}
for r in ("p1-classes", "p2-props", "p3-profiles", "p4-tps", "p5-init", "p6-dps", "p7-import", "p8-mockleader", "p9-webenv", "p10-hier", "baseline", "control-tag", "contaminated"):
    V["row_" + r.replace("-", "_")] = ("core", r"^ROW " + re.escape(r) + r" ·(?:.*\n)*?  census: FeedTwinTest · (ctx#\d+ (?:NEW|reused) beans \d+ \(\d+ TiffinBox's\) · cache size \d+ misses \d+)")
vals = {}
for k, (c, rx) in V.items():
    m = re.search(rx, cap[c], re.M)
    if not m:
        print(f"readme02: {k}: not found in .r-{c}.out"); sys.exit(1)
    vals[k] = m.group(1)
for k, v in md5.items(): vals["md5_" + k] = v
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
miss = sorted(set(re.findall(r"\{\{(\w+)\}\}", t)) - set(vals))
if miss: print("readme02: template names with no value:", miss); sys.exit(1)
out = re.sub(r"\{\{(\w+)\}\}", lambda m: vals[m.group(1)], t)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("README.md written:", hashlib.md5(out.encode()).hexdigest(), "·", len(out.splitlines()), "lines")
