#!/usr/bin/env python3
"""readme04.py UNITDIR — writes UNITDIR/README.md from harness/README.tmpl: every {{name}} is a value read off a shipped capture (.r-*.out) by
the regex below - never typed. A name whose regex finds nothing stops the generator (exit 1, README not written). Prints the md5 it wrote."""
import hashlib, os, re, sys
u = sys.argv[1]
ks = [k for k in ("build", "core", "verify", "exercise") if os.path.exists(f"{u}/.r-{k}.out")]
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in ks}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in ks}
OV = r"^U04 OVERRIDE "
V = {
 "files": ("build", r"^  files: (\d+) · "), "added": ("build", r"added lines \(\^\+\[\^\+\]\): (\d+)"), "removed": ("build", r"removed lines \(\^-\[\^-\]\): (\d+)"),
 "main": ("build", r"main code files in the diff \(src/main or a pom\.xml\): (\d+)"),
 "jar": ("core", r"^  after: maven exit 0 · jar md5 ([0-9a-f]{32})"), "libs": ("core", r"^  after: maven exit 0 · jar md5 [0-9a-f]{32} · BOOT-INF/lib jars (\d+)"),
 "classes": ("core", r"^  after: (\d+) classes · \d+ tests"), "tests": ("core", r"^  after: \d+ classes · (\d+) tests"),
 "w_last": ("core", r"^    (context cache: \d+ contexts loaded in this test JVM, \d+ held, last by \w+)\n  the witness's lines before/ = after/ byte for byte: yes"),
 "ctx1": ("core", r"^  ctx#1 after: (\d+) classes"), "ctx1_beans": ("core", r"^  ctx#1 after: \d+ classes · beans / TiffinBox's (\S+)"), "contexts": ("core", r"^  ctx#1 after: .* · contexts (\d+)$"),
 "row_real": ("core", OV + r"real \(no override\) · (proxy=\w+ · mock=\w+ · spy=\w+ · cacheEntryAfterTwoCalls=\w+)"),
 "row_mock": ("core", OV + r"@MockitoBean · (proxy=\w+ · mock=\w+ · spy=\w+ · cacheEntryAfterTwoCalls=\w+ · sameResultObject=\w+ · findAll invocations recorded=\d+)"),
 "row_spy": ("core", OV + r"@MockitoSpyBean · (proxy=\w+ · mock=\w+ · spy=\w+ · cacheEntryAfterTwoCalls=\w+ · sameResultObject=\w+ · findAll invocations recorded=\d+)"),
 "row_testbean": ("core", OV + r"@TestBean \([^)]*\) · (proxy=\w+ · mock=\w+ · spy=\w+ · cacheEntryAfterTwoCalls=\w+ · sameResultObject=\w+ · findAll invocations recorded=\d+)"),
 "enforce": ("core", r"^EXCEPTION LINE: (?:Caused by: )?java\.lang\.IllegalStateException: (Unable to override bean: there are no beans of type [^ ]+)"),
 "twobeans": ("core", r"^EXCEPTION LINE: (?:Caused by: )?java\.lang\.IllegalStateException: (Unable to select a bean to override: found \d+ beans of type \S+ .*)$"),
 "profile": ("core", r"^U04 PROFILE (cooks=\d+ · token=[^·]+)·"), "mask": ("core", r"^U04 MASKPLANT cooks=\d+ · (token=[^·]+)·"),
 "runner": ("core", r"^(U04 RUNNER spring\.cache\.type=redis: RedisCacheConfiguration beans=\d+)"),
 "leak_suite": ("core", r"^== row leak · [^\n]*\nsuite totals \([^)]*\): ([^\n]+)"),
 "testyaml": ("core", r"^== row testyaml1 · [^\n]*\nsuite totals \([^)]*\): ([^\n]+)"), "testyaml2": ("core", r"^== row testyaml2 · [^\n]*\nsuite totals \([^)]*\): ([^\n]+)"),
 "ex_broken": ("exercise", r"^broken: rc \d+ · .* · ((?:SOLVED|REFUSED).*)$"), "ex_solution": ("exercise", r"^solution: rc \d+ · .* · ((?:SOLVED|REFUSED).*)$"),
 "ex_near": ("exercise", r"^near-miss-no-assertion: rc \d+ · .* · ((?:SOLVED|REFUSED).*)$"),
}
if "verify" in cap:
    V["verify"] = ("verify", r"^after:   (container-tests: \d+ classes · \d+ tests · \d+ failures)")
vals = {}
for k, (c, rx) in V.items():
    m = re.search(rx, cap.get(c, ""), re.M)
    if not m:
        print(f"readme04: {k}: not found in .r-{c}.out"); sys.exit(1)
    vals[k] = m.group(1)
if "verify" not in vals: vals["verify"] = "NOT RUN in this receipt (VERIFY=0)"
nb = re.search(r"^== row nested · .*?(?=^== row |\Z)", cap["core"], re.M | re.S)
vals["nested_n"] = str(len(re.findall(r"^ctx#\d+: .* probeTopBean=true probeNestedBean=true$", nb.group(0) if nb else "", re.M)))
lb = re.search(r"^== row leak · .*?(?=^== row |\Z)", cap["core"], re.M | re.S)
vals["leak_n"] = str(len(re.findall(r"^ctx#\d+: .* · cooks=1 probe\.local=planted-local-yaml ", lb.group(0) if lb else "", re.M)))
for k, v in md5.items(): vals["md5_" + k] = v
vals["md5_verify_s"] = f" · verify `{md5['verify']}`" if "verify" in md5 else ""
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
miss = sorted(set(re.findall(r"\{\{(\w+)\}\}", t)) - set(vals))
if miss: print("readme04: template names with no value:", miss); sys.exit(1)
out = re.sub(r"\{\{(\w+)\}\}", lambda m: vals[m.group(1)], t)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("README.md written:", hashlib.md5(out.encode()).hexdigest(), "·", len(out.splitlines()), "lines")
