#!/usr/bin/env python3
"""readme01.py UNITDIR — writes UNITDIR/README.md from harness/README.tmpl: every {{name}} is a value read off a shipped capture (.r-*.out) by
the regex below - never typed (unit 02's readme02.py, its names re-pointed). A name whose regex finds nothing stops the generator (exit 1,
README not written). The exercise's sentence is read off .r-exercise.out and its words counted here. Prints the md5 it wrote."""
import hashlib, re, sys
u = sys.argv[1]
K = ("tree", "core", "exercise", "stale")
cap = {k: open(f"{u}/.r-{k}.out", encoding="utf-8").read() for k in K}
md5 = {k: hashlib.md5(open(f"{u}/.r-{k}.out", "rb").read()).hexdigest() for k in K}
core = cap["core"]
cen = core[core.index("== CENSUS run"):core.index("== PLANTS run")]
pla = core[core.index("== PLANTS run"):core.index("== SOURCE READS")]
cap["cen"], cap["pla"] = cen, pla
def blk(name):  # one class's block in the CENSUS run
    m = re.search(r"^  " + name + r": tests .*?(?=^  \w+: tests |^  the witness's last line)", cen, re.M | re.S)
    return m.group(0) if m else ""
for c in ("ProbeEnvMockTest", "FullStackTest", "FeedTest", "ProbeEnvRandomportTest", "ProbeEnvNoneTest", "ProbeMainMethodTest"):
    cap["b:" + c] = blk(c)
V = {
 "boot": ("core", r"the parent spring-boot-starter-parent <version>([^<]+)</version>"),
 "tomcat": ("core", r"<tomcat\.version>([^<]+)</tomcat\.version>"), "tomcat_line": ("core", r"pom\.xml: :(\d+) <tomcat\.version>"),
 "hash_after": ("tree", r"\.\./c11-unit02/after ([0-9a-f]{32}) · \.\./c11-tiffinbox \1$"), "tiffin_eq": ("tree", r"byte for byte \(target/ excluded\): (yes|no)$"),
 "git_tree": ("tree", r"HEAD:c11-tiffinbox ([0-9a-f]{40}) · HEAD:c11-unit02/after \1$"), "harness_in_anchor": ("tree", r"Probe\*, Plant\*\): (\d+)$"),
 "timing_files": ("tree", r"TIMING TRIES\): (\d+) found$"),
 "argline": ("cen", r"contained in the fork's JVM arguments as one run: (yes|NO) \(S11\.20\)"),
 "mock_beans": ("b:ProbeEnvMockTest", r"ctx#\d+ NEW · beans (\d+) · "), "mock_tb": ("b:ProbeEnvMockTest", r"TiffinBox's \(com\.tiffinbox\) (\d+)"),
 "mock_cc": ("b:ProbeEnvMockTest", r"context class (\w+) · "), "mock_ws": ("b:ProbeEnvMockTest", r"· web server: (none)"),
 "mock_cond": ("b:ProbeEnvMockTest", r"condition report: (.*)$"),
 "fst_class_ann": ("core", r"FullStackTest's class annotations: (.*) · field annotations"), "fst_mock_line": ("core", r"FullStackTest: .* · :(\d+) @MockitoBean"),
 "fst_beans": ("b:FullStackTest", r"ctx#\d+ NEW · beans (\d+) · "), "fst_tb": ("b:FullStackTest", r"TiffinBox's \(com\.tiffinbox\) (\d+)"),
 "fst_mocks": ("b:FullStackTest", r"mocks (\d+) \["), "fst_mock_names": ("b:FullStackTest", r"mocks \d+ \[(.*)\]"),
 "fst_ws": ("b:FullStackTest", r"web server: (\w+)$"), "fst_cond": ("b:FullStackTest", r"condition report: (.*)$"),
 "filter_method": ("b:FullStackTest", r"filters: (getBeanNamesForType\(.*?\)) = "), "fst_filters": ("b:FullStackTest", r"allowEagerInit=false\) = (\d+)"),
 "fst_filters_eager": ("b:FullStackTest", r"allowEagerInit=true: (\d+)\)"), "fst_regs": ("b:FullStackTest", r"FilterRegistrationBean beans (\d+)"),
 "fst_chains": ("b:FullStackTest", r"SecurityFilterChain beans (\d+)"), "fst_bind": ("b:FullStackTest", r"\(matched before masking\): (yes \[[^\]]*\])"),
 "rp_line": ("b:ProbeEnvRandomportTest", r"(ctx#\d+ reused · beans \d+)"), "feed_beans": ("b:FeedTest", r"ctx#\d+ NEW · beans (\d+) · "),
 "feed_ws": ("b:FeedTest", r"web server: (\w+)$"), "feed_bind": ("b:FeedTest", r"\(matched before masking\): (yes \[[^\]]*\])"),
 "none_cause": ("b:ProbeEnvNoneTest", r"(No qualifying bean of type '[^']*HttpSecurity' available)"),
 "chain_line": ("core", r"TiffinBoxSecurity\.java: :(\d+) SecurityFilterChain tiffinBoxChain"),
 "main_cause": ("b:ProbeMainMethodTest", r"Caused by: java\.lang\.IllegalStateException: (Cannot use main method as no @SpringBootConfiguration-annotated class is available)"),
 "app_anns": ("core", r"class annotations :\d+-\d+ ((?:@\w+ ?)+) · a main"), "app_sba": ("core", r"@SpringBootApplication (\d+)"),
 "app_sbc": ("core", r"@SpringBootConfiguration (\d+)"), "app_main": ("core", r"a main method (\d+)$"),
 "main_line": ("core", r"TiffinBoxServer\.java: .* · :(\d+) public static void main"), "kitchen_line": ("core", r"TiffinBoxServer\.java: :(\d+) kitchen\.close\(\);"),
 "yaml_line": ("core", r"application\.yaml: :(\d+) threads: :\d+ virtual: :(?:\d+) enabled: true"),
 "billing_line": ("core", r"BillingRuns\.java: :(\d+) Thread\.ofVirtual"), "dash_line": ("core", r"Dashboard\.java \(tiffinbox-core\): :(\d+) "),
 "vt_plant": ("pla", r"^  PlantVirtualTest: .*\n(?:    .*\n)*?    virtual threads at rest after the class \(jcmd JSON dump of the fork\): (\d+)"),
 "ob_samples": ("cen", r"outbound sampler: \d+ samples in this class \((\d+) in the fork so far\), non-loopback remote ends in the fork so far \d+\n  the witness's last line"),
 "ob_pids": ("cen", r"^  outbound: sampler pids (\d+) · "), "ob_count": ("cen", r"^  outbound: sampler pids \d+ · non-loopback remote ends, deduplicated per pid: (\d+)$"),
 "ob_classifier": ("cen", r"the sampler's loopback test on fixed strings: (.*)$"),
 "ob_plant": ("pla", r"^  outbound: sampler pids \d+ · non-loopback remote ends, deduplicated per pid: (\d+ \[.*\])$"),
 "census_ctx": ("cen", r"the witness's last line: context cache: .*still (\d+) contexts loaded"), "census_witness": ("cen", r"the witness's last line: (context cache: .*)$"),
 "c6_94": ("core", r'^  :94 "([^"]+)"$'), "c6_127": ("core", r'^  :127 "([^"]+)"'),
 "ex_sentence": ("exercise", r'^EXERCISE — exercise/check\.sh: "([^"]+)"'),
 "ex_broken": ("exercise", r"^broken: rc \d+ · .* · (FAIL: .*)$"), "ex_solution": ("exercise", r"^solution: rc 0 · .* · (PASS: .*)$"),
 "ex_mock": ("exercise", r"^near-miss-mock: rc \d+ · .* · (FAIL: REFUSED: MOCK.*)$"), "ex_seconly": ("exercise", r"^near-miss-security-only: rc \d+ · .* · (FAIL: .*)$"),
}
vals = {}
for k, (c, rx) in V.items():
    m = re.search(rx, cap[c], re.M)
    if not m:
        print(f"readme01: {k}: not found in {c}"); sys.exit(1)
    vals[k] = m.group(1)
vt = re.findall(r"virtual threads at rest after the class \(jcmd JSON dump of the fork\): (\d+)", cen)
vals["vt_rest"] = f"{' '.join(vt)} ({len(vt)} classes; {'all 0' if set(vt) == {'0'} else 'NOT all 0'})"
vals["ex_words"] = str(len(vals["ex_sentence"].split()))
vals["fst_class_ann"] = "`" + "` + `".join(vals["fst_class_ann"].split()) + "`"
vals["app_anns"] = str(len(vals["app_anns"].split())) + " annotations (`" + "`, `".join(vals["app_anns"].split()) + "`)"
for k, v in md5.items(): vals["md5_" + k] = v
t = open(f"{u}/harness/README.tmpl", encoding="utf-8").read()
miss = sorted(set(re.findall(r"\{\{(\w+)\}\}", t)) - set(vals))
if miss: print("readme01: template names with no value:", miss); sys.exit(1)
out = re.sub(r"\{\{(\w+)\}\}", lambda m: vals[m.group(1)], t)
open(f"{u}/README.md", "w", encoding="utf-8").write(out)
print("README.md written:", hashlib.md5(out.encode()).hexdigest(), "·", len(out.splitlines()), "lines")
